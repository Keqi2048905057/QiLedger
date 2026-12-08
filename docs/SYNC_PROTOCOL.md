# Ledger 同步协议（SYNC_PROTOCOL）

| 项目 | 内容 |
| --- | --- |
| 版本 | **v2.0（PHASE-00-R1 整改版）** |
| 文档状态 | `[已确认]` 结构基线；字段级细节由 PHASE-04 冻结 |
| 权威性 | PHASE-15 的实现必须与本文档逐条对应；任何偏离必须先改本文件 |
| 关联 | ARCHITECTURE §5、DATABASE §3.9~§3.11 与 §4.5~§4.9、API_SPEC §4、ACCOUNTING_RULES INV-06/INV-09 |
| 整改依据 | 审查报告 B-02~B-22、C-06、C-08、E-05 |

> **v2.0 相对 v1.0 的实质变化**（每条对应一项审查问题，详见 `management/PHASE00_REMEDIATION.md`）
>
> | 变化 | 审查 ID |
> | --- | --- |
> | 明确"本地 revision"与"服务端 version"是两个独立计数器，本地编辑**不再**自增服务端语义的 version | B-03 / B-04 |
> | 增量游标统一为 `change_log.seq`（服务端权威），删除 `server_seq` 混称 | B-01 |
> | resolve 请求/响应完整定义，且解决动作必须写入 `change_log` 生成可同步变更 | B-05 / B-06 |
> | Outbox 折叠改为"按 base_version / client_op_id 正确继承"的规则，删除后恢复不再被折叠成永久删除 | B-07 / B-08 / B-09 |
> | Outbox 增加 `base_payload`（三向合并必需） | B-10 |
> | 冲突记录增加 `sync_model`、`device_id`、`resolved_by_device_id`，明确其同步模型 | B-11 |
> | 删除/修改冲突的优先级与判定结果统一为一张决策表 | B-12 |
> | 新增服务端生成的 `server_updated_at` 作为 LWW 唯一仲裁基准 | B-13 / C-06 |
> | push/pull/bootstrap/conflicts/resolve 五类报文完整定义 | B-14 |
> | 删除 `client_seq`、`next_push_hint`，改为 `batch_id` / `next_cursor` / `has_more` | B-15 |
> | 定义匿名离线用户（local_user_uuid）与登录合并流程 | B-16 |
> | 恢复操作必须携带 `base_version` 与 `restore_epoch` 保护 | B-17 |
> | 客户端与服务端共用同一张冲突状态转换表 | B-18 |

---

## 1. 目标与场景

| 场景 | 要求 | 见章节 |
| --- | --- | --- |
| 离线新增/编辑/删除 | 本地立即生效，联网后自动推送 | §3 §4 |
| 多设备交替写入 | 最终一致，无静默丢数据 | §5 §6 |
| 重复推送（弱网重试） | 幂等，不产生重复记录 | §4.3 |
| 推送时服务端已被他端修改 | 检测版本冲突，按 §6 决策表处理并留痕 | §6 |
| 删除传播 | 软删除同步到所有设备 | §9 |
| 首次同步 | 新设备全量 bootstrap 后进入增量 | §7 |
| 网络恢复 | 退避重试、有序重放、失败可见 | §3.3 §10 |
| 匿名离线用户登录 | 本地匿名数据合并到账号，不重复不丢失 | §8 |
| 设备被撤销 | 未同步数据保留、同步暂停、可导出 | §11.5 |

## 2. 核心机制总览

| 机制 | 设计 | 权威字段 |
| --- | --- | --- |
| Outbox | 客户端本地表，与业务写入同事务 | `outbox.id` |
| 增量游标 | **服务端** `change_log.seq`（全局单调），客户端存 `sync_state.cursor` | `change_log.seq` |
| 本地版本 | 客户端 `local_revision`，仅为本地派生缓存与 UI 用，**不参与服务端判定** | `*.local_revision` |
| 服务端版本 | 记录级 `version`，由服务端在每次成功写入时 +1 | `*.version` |
| 幂等键 | `client_op_id`（UUIDv7），服务端主键 `(user_id, client_op_id)` | `idempotency_keys` |
| 冲突仲裁时间 | **服务端**生成 `server_updated_at`，客户端时间只作展示 | `*.server_updated_at` |
| 三向合并 | 需要 `base_payload` + `local_payload` + `server_payload` 三份快照 | `outbox.base_payload` |
| 冲突记录 | 服务端 `sync_conflicts`（权威）/ 客户端 `conflicts`（镜像） | `sync_conflicts.id` |
| 传输 | HTTPS + JSON，单批 ≤ 200 op 且 ≤ 1 MB | — |

### 2.1 两个版本计数器（B-03 / B-04 / B-19 的核心结论）

| 名称 | 所在端 | 谁写 | 语义 | 是否用于冲突判定 |
| --- | --- | --- | --- | --- |
| `local_revision` | 客户端业务表 | 客户端本地写事务，每次本地写 +1 | "本地这条记录被改过几次"，用于 UI 刷新与乐观更新 | **否** |
| `version` | 服务端业务表 | **仅**服务端 | 服务端权威版本，每次服务端成功写入 +1 | **是**（`base_version` 与之比对） |
| `sync_base_version` | 客户端业务表 | 客户端，仅在 pull 应用服务端快照时写入 | 本地记录"最后一次与服务端对齐时的 version" | 是（推送时作为 `base_version`） |

**强制规则**

| ID | 规则 |
| --- | --- |
| V-01 | 客户端本地编辑**只**增加 `local_revision`，**绝不**修改 `version` 或 `sync_base_version` |
| V-02 | 推送时 `base_version` **必须**取 `sync_base_version`，禁止取 `version` 或 `local_revision` |
| V-03 | 服务端 `applied` 后，客户端把返回的 `version` 写入 `version` **且** 写入 `sync_base_version`，`local_revision` 保持不变 |
| V-04 | 同一实体被本地连续编辑多次时，`sync_base_version` 保持不变（同一基线），由 §3.4 折叠规则处理 |
| V-05 | `version` 只在服务端产生；客户端 `version` 字段是服务端版本在本地只读镜像，值为 0 表示"服务端尚无此记录" |

> 这一条解决了 v1.0 的致命歧义："本地编辑 +1 后又拿它当 base_version 提交"，会让服务端误判为并发冲突或误判为已同步。

## 3. Outbox 设计

### 3.1 表结构（字段级，见 DATABASE §4.5）

| 字段 | 类型 | 说明 |
| --- | --- | --- |
| `id` | INTEGER PK AUTOINCREMENT | 本地 FIFO 顺序 |
| `client_op_id` | TEXT UNIQUE NOT NULL | UUIDv7，幂等键 |
| `user_id` | TEXT NULL | 匿名期为 `local_user_uuid`，登录后回填账号 id |
| `entity` | TEXT NOT NULL | `account` / `category` / `transaction` / `transfer` / `budget` |
| `entity_id` | TEXT NOT NULL | 实体 id |
| `operation` | TEXT NOT NULL | `upsert` / `delete`（删除即 `deleted_at` 非空的 upsert 的语义别名） |
| `payload` | TEXT NOT NULL | **变更后**完整快照 JSON |
| `base_payload` | TEXT NULL | **变更前**基线快照 JSON（新建为 NULL，等价于空对象） |
| `base_version` | INTEGER NOT NULL | 提交基线 = 生成该 op 时的 `sync_base_version` |
| `restore_epoch` | INTEGER NOT NULL DEFAULT 0 | 该实体在本地被"删除→恢复"的次数，用于防止折叠误判 |
| `device_id` | TEXT NOT NULL | 来源设备 |
| `created_at` | INTEGER NOT NULL | UTC 毫秒 |
| `attempt_count` | INTEGER NOT NULL DEFAULT 0 | |
| `last_error_code` | TEXT NULL | 错误码（不含 payload） |
| `next_retry_at` | INTEGER NOT NULL DEFAULT 0 | 指数退避 |
| `state` | TEXT NOT NULL DEFAULT 'pending' | `pending` / `inflight` / `failed_visible` / `blocked` |

索引：`idx_outbox_pending(state, next_retry_at, id)`、`uq_outbox_client_op(client_op_id)`。

### 3.2 入队规则

```dart
// 示意（非最终实现）。注意：本地编辑只动 local_revision。
await db.transaction(() async {
  final base = await dao.findTx(entity.id);              // 变更前快照
  final updated = entity.copyWith(
    localRevision: (base?.localRevision ?? 0) + 1,
    // version / syncBaseVersion 一律不动
  );
  await dao.upsertTx(updated);

  final pending = await outboxDao.findPendingFor('transaction', entity.id);
  final baseVersion = pending?.baseVersion ?? (base?.syncBaseVersion ?? 0);

  await outboxDao.enqueue(OutboxOp(
    clientOpId: uuidV7(),
    entity: 'transaction',
    entityId: entity.id,
    operation: updated.deletedAt == null ? 'upsert' : 'delete',
    payload: updated.toSyncJson(),
    basePayload: pending?.basePayload ?? (base?.toSyncJson() ?? '{}'), // 继承最早基线
    baseVersion: baseVersion,                                          // 继承最早基线
    restoreEpoch: pending?.restoreEpoch ?? 0,
    createdAt: nowUtcMillis(),
  ));
});
```

**强制规则**

| ID | 规则 |
| --- | --- |
| O-01 | 业务写入与 Outbox 入队必须在同一事务内 |
| O-02 | `payload` 为变更后完整快照，不做字段级 diff |
| O-03 | 同一 `entity_id` 的多个 pending op 在发送前**允许**折叠，但必须满足 §3.4 全部条件 |
| O-04 | Outbox 按 `id` 升序发送（FIFO），保证同一实体的先后语义 |
| O-05 | 收到 `applied` 后删除该 outbox 行，并把 `version` / `sync_base_version` 更新为响应值 |
| O-06 | 收到 `conflict` 后删除该 outbox 行，按 §6.6 写入本地 `conflicts` 镜像 |
| O-07 | 收到 `rejected` 后移到 `state='failed_visible'`，不删除（用户需修数据），错误码可读 |
| O-08 | 折叠**只能**发生在 `state='pending'` 的行之间；`inflight` 行不可折叠 |
| O-09 | 新 op 的 `base_payload` 与 `base_version` **必须继承**该实体最早 pending op 的值，不得取最近一次 |

### 3.3 重试与退避

| 重试次数 | 等待（秒） |
| --- | --- |
| 1 | 2 |
| 2 | 5 |
| 3 | 15 |
| 4 | 60 |
| 5 | 300 |
| ≥ 6 | 停止自动重试，`state='blocked'`，UI 顶部横幅 + 设置页可见 |

- `4xx`（除 `429`）不重试：`rejected` → `failed_visible`（多为校验错误）。
- `401` 触发令牌刷新（见 §12.2 并发刷新）；刷新失败则 `suspended` 并提示登录。
- `409 VERSION_CONFLICT` 不重试，直接进入冲突流程。
- `5xx` 与网络错误走退避。`429` 按 `Retry-After` 退避。

### 3.4 折叠规则（B-07 / B-08 / B-09 的核心）

> v1.0 的规则是"同 entity_id 只保留最后一条（删除优先）"。这条规则会把"删除→恢复"折叠成永久删除，是**静默丢数据**缺陷。

折叠判定（必须逐条满足，任一不满足则**不折叠**，按 FIFO 逐条发送）：

| # | 条件 | 理由 |
| --- | --- | --- |
| C1 | 两条 op 的 `entity_id`、`entity` 相同 | 只有同实体才能合并 |
| C2 | 两条 op 均为 `state='pending'` | `inflight` 可能已被服务端接收，合并会导致幂等键失效 |
| C3 | 两条 op 的 `base_version` **相同** | 不同基线意味着中间态可能已被服务端确认过，合并会丢失一次服务端版本推进 |
| C4 | 两条 op 的 `restore_epoch` **相同** | 期间发生过"恢复"则必须按真实顺序发送 |
| C5 | 前一条的 `payload.deleted_at` 为 NULL 且后一条为 NULL，**或**两条 `deleted_at` 同时为 NULL 之外的一致状态 | 见下表 |

**折叠结果矩阵**（仅当 C1~C4 均满足）：

| 前一条 | 后一条 | 是否折叠 | 结果 |
| --- | --- | --- | --- |
| upsert (未删) | upsert (未删) | 是 | 合并为一条 upsert：`payload`=后一条，`base_payload`/`base_version`=前一条（最早），`client_op_id` 保留**最早**一条 |
| upsert (未删) | delete | 是 | 合并为一条 delete，`base_payload`/`base_version` 取最早 |
| delete | upsert (未删) **且 `restore_epoch` 已 +1** | **否** | 必须按 FIFO 先发 delete 再发 restore；C4 已拦截 |
| delete | upsert (未删) **且 `restore_epoch` 未变** | 是 | 等价于原地编辑，合并为一条 upsert |
| delete | delete | 是 | 保留一条 delete |
| 任意 | 后续 `restore_epoch` 变化 | **否** | 折叠终止点，后续独立发送 |

**client_op_id 继承规则**：折叠后保留**最早**一条的 `client_op_id`。若服务端此前已接收过该 `client_op_id`（重试场景），幂等表命中会返回首次结果，因此用最新值重放会产生一次真实写入——这正是我们要避免的；用最早值 + 最新 payload 的组合同样**不被允许**，正确做法是见 O-10。

| ID | 规则 |
| --- | --- |
| O-10 | 折叠产生的新 op **必须使用新的 `client_op_id`**，并删除被折叠的行；禁止复用被折叠行的 `client_op_id`（避免幂等表返回旧结果）。仅当折叠后的 op 与被折叠的**唯一**一条内容完全相同时才可复用。 |
| O-11 | 服务端收到 `client_op_id` 已在幂等表中、但 `payload` 哈希不同时，返回 `IDEMPOTENCY_MISMATCH(409)`，不得静默应用 |

> O-10 与 O-11 共同堵住"复用幂等键 + 新内容"导致服务端返回旧结果的漏洞。

## 4. 推送流程（Push）

### 4.1 请求

`POST /sync/push`

```json
{
  "batch_id": "0193a1c4-7f2e-7d31-9d5f-1a2b3c4d5e6f",
  "device_id": "0193a1c4-1111-7d31-9d5f-1a2b3c4d5e6f",
  "cursor": 10410,
  "ops": [
    {
      "client_op_id": "0193a1c4-2222-7d31-9d5f-1a2b3c4d5e6f",
      "entity": "transaction",
      "entity_id": "0193a1c4-3333-7d31-9d5f-1a2b3c4d5e6f",
      "operation": "upsert",
      "base_version": 3,
      "restore_epoch": 0,
      "payload": {
        "id": "0193a1c4-3333-7d31-9d5f-1a2b3c4d5e6f",
        "kind": "expense",
        "amount_minor": 1250,
        "account_id": "0193a1c4-4444-7d31-9d5f-1a2b3c4d5e6f",
        "category_id": "0193a1c4-5555-7d31-9d5f-1a2b3c4d5e6f",
        "occurred_at": "2026-12-08T01:00:00Z",
        "occurred_local_date": "2026-12-08",
        "occurred_tz": "Asia/Shanghai",
        "occurred_offset_minutes": 480,
        "currency": "CNY",
        "currency_scale": 2,
        "note": "早餐",
        "deleted_at": null
      }
    }
  ]
}
```

| 字段 | 必需 | 说明 |
| --- | --- | --- |
| `batch_id` | 是 | 本次批次 UUID，服务端写入 `idempotency_keys.batch_id`，便于整批重放追踪。**替代 v1.0 的 `client_seq`** |
| `device_id` | 是 | 必须与 `X-Device-Id` 一致，否则 `DEVICE_MISMATCH(403)` |
| `cursor` | 否 | 客户端当前 `sync_state.cursor`，供服务端计算"客户端可见水位"，用于 §6.6 判定"客户端是否已看到冲突方的写入" |
| `ops[]` | 是 | 1 ~ 200 条，总大小 ≤ 1 MB |

### 4.2 响应

```json
{
  "data": {
    "batch_id": "0193a1c4-7f2e-7d31-9d5f-1a2b3c4d5e6f",
    "results": [
      {
        "client_op_id": "0193a1c4-2222-7d31-9d5f-1a2b3c4d5e6f",
        "entity": "transaction",
        "entity_id": "0193a1c4-3333-7d31-9d5f-1a2b3c4d5e6f",
        "status": "applied",
        "version": 4,
        "server_seq": 10421,
        "server_updated_at": "2026-12-08T03:21:07Z",
        "idempotent_replay": false
      },
      {
        "client_op_id": "0193a1c4-6666-7d31-9d5f-1a2b3c4d5e6f",
        "entity": "transaction",
        "entity_id": "0193a1c4-7777-7d31-9d5f-1a2b3c4d5e6f",
        "status": "conflict",
        "conflict_id": "0193a1c4-8888-7d31-9d5f-1a2b3c4d5e6f",
        "server_version": 5,
        "server_seq": 10422,
        "server_payload": { "id": "…", "amount_minor": 1500, "deleted_at": null },
        "server_updated_at": "2026-12-08T03:20:55Z",
        "conflict_kind": "field"
      },
      {
        "client_op_id": "0193a1c4-9999-7d31-9d5f-1a2b3c4d5e6f",
        "entity": "account",
        "entity_id": "0193a1c4-aaaa-7d31-9d5f-1a2b3c4d5e6f",
        "status": "rejected",
        "error_code": "DEPENDENCY_FAILED",
        "retryable": false
      }
    ],
    "max_server_seq": 10422
  },
  "meta": { "request_id": "…" }
}
```

`status` 取值：`applied` / `conflict` / `rejected`。**不存在** `next_push_hint`（v1.0 遗留的无定义字段，已删除）。

### 4.3 服务端处理单条 op 的判定表

按顺序判定，命中即返回：

| # | 条件 | 结果 |
| --- | --- | --- |
| 1 | `(user_id, client_op_id)` 命中幂等表且 payload 哈希一致 | `applied`（回放首次结果，`idempotent_replay=true`） |
| 2 | 命中幂等表但 payload 哈希不一致 | `rejected: IDEMPOTENCY_MISMATCH` |
| 3 | 实体不存在于该用户域（含跨用户） | `upsert`: 创建，`version=1`，写 `change_log`；`delete`: `rejected: NOT_FOUND` |
| 4 | `operation=upsert` 且实体存在但已软删除 | 见 §6.3 决策表（可能为"恢复"或"删除 vs 修改"冲突） |
| 5 | `operation=upsert` 且 `base_version == 当前 version` | 更新，`version+1`，写 `change_log` |
| 6 | `operation=delete` 且 `base_version == 当前 version` | 软删除，`version+1`，写 `change_log` |
| 7 | `base_version != 当前 version` | 进入 §6.3 决策表 |
| 8 | 业务校验失败（金额/退款/依赖/唯一） | `rejected` + 对应错误码（见 API_SPEC §1.3） |

**事务边界**：一个 push 批次在**单事务**内处理全部 op；任一 op 触发数据库异常则整批回滚（幂等表也回滚），客户端重试安全。

**写入顺序**：业务表 → `change_log`（同一事务）→ `idempotency_keys`。`change_log.seq` 由序列生成，事务提交前分配，回滚则作废。

## 5. 拉取流程（Pull）

### 5.1 请求

`GET /sync/pull?cursor=10410&limit=200`

| 参数 | 默认 | 范围 | 说明 |
| --- | --- | --- | --- |
| `cursor` | 0 | ≥0 | 上次应用成功的 `change_log.seq`；0 表示从头（等同于需要 bootstrap） |
| `limit` | 200 | 1–500 | |

### 5.2 响应

```json
{
  "data": {
    "changes": [
      {
        "seq": 10421,
        "entity": "transaction",
        "entity_id": "0193a1c4-3333-7d31-9d5f-1a2b3c4d5e6f",
        "operation": "upsert",
        "version": 4,
        "origin_device_id": "0193a1c4-1111-7d31-9d5f-1a2b3c4d5e6f",
        "server_updated_at": "2026-12-08T03:21:07Z",
        "payload": { "id": "…", "amount_minor": 1250, "deleted_at": null }
      }
    ],
    "next_cursor": 10421,
    "has_more": false
  },
  "meta": { "request_id": "…" }
}
```

### 5.3 客户端应用逻辑

```dart
// 示意。整个页在单事务内应用，游标仅在成功后推进。
await db.transaction(() async {
  for (final c in changes) {
    final local = await dao.find(c.entity, c.entityId);

    if (local == null) {
      await dao.upsertFromServer(c.payload,
        version: c.version, syncBaseVersion: c.version, serverUpdatedAt: c.serverUpdatedAt);
      continue;
    }

    final hasPending = await outboxDao.hasPending(c.entity, c.entityId);
    if (!hasPending) {
      // 无本地未推送变更：服务端快照即权威
      await dao.upsertFromServer(c.payload,
        version: c.version, syncBaseVersion: c.version, serverUpdatedAt: c.serverUpdatedAt);
      continue;
    }

    // 有本地未推送变更：绝不能直接覆盖（会静默丢本地编辑）。
    // 保留本地记录不动，仅记录"服务端有新版本"，交由下一次 push 触发三向合并/冲突。
    await dao.markRemoteAhead(c.entity, c.entityId,
        serverVersion: c.version, serverUpdatedAt: c.serverUpdatedAt);
  }
  await state.setCursor(resp.nextCursor);
});
```

| ID | 规则 |
| --- | --- |
| PL-01 | 游标只在整页应用成功后推进；失败保留原游标并整页回滚 |
| PL-02 | `has_more=true` 时继续拉取，单轮同步最多连续 10 页，之后让出线程 |
| PL-03 | push 与 pull 不得并发操作同一记录；SyncRunner 内部串行化（见 §12.1） |
| PL-04 | 新设备/游标失效必须先 bootstrap，再进入 pull |
| PL-05 | `change_log` 保留 90 天；`cursor` 早于最小保留 seq 时返回 `410 CURSOR_EXPIRED`，客户端改走 bootstrap |
| PL-06 | **禁止"跳过自身回放"**：即使 `origin_device_id == 本机`，也必须应用。原因：同一设备重装/换库后设备 id 复用，跳过会导致该设备永远收不到自己的历史写入 |
| PL-07 | 本地有 pending 变更时，pull **不得**覆盖本地记录（v1.0 的 `c.version > local.version` 判断错误，因为本地 version 不是服务端版本） |

## 6. 冲突检测与处理

### 6.1 冲突定义

冲突 = 客户端提交的 `base_version` 与服务端当前 `version` 不一致，且 §6.4 的三向合并未能无损完成。

### 6.2 字段分级（B-02 / 决策 D-02）

| 级别 | 字段（`entity.field`） | 合并规则 | 依据 |
| --- | --- | --- | --- |
| **F 级（财务强一致）** | `amount_minor`、`opening_balance_minor`、`credit_limit_minor`、`fee_minor`、`currency`、`currency_scale`、`kind`、`account_id`、`from_account_id`、`to_account_id`、`category_id`、`related_transaction_id`、`source_transfer_id`、`fee_transaction_id`、`period_start`、`statement_day`、`repayment_day`、`deleted_at`（删除/恢复状态本身） | **禁止自动合并**，一律人工确认 | D-02 |
| **S 级（结构/标识）** | `parent_id`、`id`、`user_id`、`origin_device_id` | 两侧都改且不同 → 人工确认 | — |
| **W 级（弱一致）** | `name`、`note`、`icon`、`color`、`sort_order`、`is_archived`、`is_hidden`、`payee`、`category_name_snapshot` | 允许自动：按 `server_updated_at` 较晚者胜 | — |
| **M 级（派生/不可合并依据）** | `refunded_minor`、`local_revision`、`version`、`sync_base_version`、`created_at`、`updated_at`、`server_updated_at`、余额/统计等一切派生值 | **绝不作为合并依据**，由服务端重算 | C-派生值 |

> **强制**：`refunded_minor` 是派生缓存，冲突解决时**不接受客户端提交值**，由服务端按未删除退款记录重算（ACCOUNTING_RULES §4 R-RF-05）。

### 6.3 服务端决策表（B-12 / B-18 的统一判定）

输入：`op`（含 `operation`、`base_version`、`restore_epoch`、`payload`）、`server`（当前行，含 `version`、`deleted_at`、`server_updated_at`）、`base`（来自 op 的 `base_payload`，用于三向合并）。

| # | 客户端 | 服务端 | 判定 | 结果 |
| --- | --- | --- | --- | --- |
| T1 | upsert（未删） | 不存在 | 新建 | `applied`，`version=1` |
| T2 | upsert（未删） | 存在、未删、`base_version==version` | 普通更新 | `applied`，`version+1` |
| T3 | upsert（未删） | 存在、未删、`base_version!=version` | 三向合并尝试 | 成功 `applied`；失败 `conflict`（`conflict_kind='field'`） |
| T4 | delete | 存在、未删、`base_version==version` | 软删除 | `applied`，`version+1`，`deleted_at=now` |
| T5 | delete | 存在、未删、`base_version!=version` | **删除 vs 修改冲突** | `conflict`（`conflict_kind='delete_vs_update'`），服务端**保持修改状态不删**，等待人工 |
| T6 | upsert（未删） | 存在、**已删**、`base_version==version`（即客户端基线就是删除后的版本） | **合法恢复** | `applied`，`deleted_at=NULL`，`version+1` |
| T7 | upsert（未删） | 存在、**已删**、`base_version!=version`） | **恢复 vs 远端再修改/删除** | `conflict`（`conflict_kind='restore_vs_delete'`），服务端保持删除态 |
| T8 | delete | 存在、**已删** | 幂等删除 | `applied`（`idempotent_noop=true`），不写 `change_log` |
| T9 | 任意 | 不存在 | `rejected: NOT_FOUND`（不暴露存在性） | — |

**删除/恢复优先级统一结论（替代 v1.0 §6.4 的四条散文）**：

1. **删除永远不自动覆盖修改**：远端有未同步修改时，删除请求转冲突（T5）。防误删优先级最高。
2. **修改永远不自动覆盖删除**：客户端基线不是删除后的版本时，恢复请求转冲突（T7）。防"幽灵复活"。
3. **只有客户端明确"看到了删除"（`base_version` == 删除后的 version）才允许恢复**（T6）。
4. **重复删除幂等**：不产生 `change_log`，不推进 `version`（T8），避免无意义的版本抖动。
5. 冲突未解决期间，该实体在两端都处于 `conflict_pending` 状态（§6.5），后续对同一实体的 op 全部返回 `rejected: ENTITY_CONFLICT_PENDING`，直到冲突解决。

### 6.4 三向合并算法（MVP）

```
输入：base（客户端持有的变更前快照）、local（客户端提交）、remote（服务端当前）
输出：merged 或 fieldConflicts[]

对每个字段 f ∈ (local ∪ remote ∪ base)：
  b, l, r = base[f], local[f], remote[f]
  if l == r                    -> 采用 l            （双方一致）
  elif l == b                  -> 采用 r            （本地未改）
  elif r == b                  -> 采用 l            （远端未改）
  else:                                              （双方都改了）
     if f 属于 W 级            -> 采用 server_updated_at 较晚一方；相等取 remote
     else                      -> fieldConflicts.add(f)

无 fieldConflicts -> merged 可提交（服务端以此结果写库，version+1，写 change_log）
否则             -> 生成 sync_conflicts 记录
```

| ID | 规则 |
| --- | --- |
| M-01 | 仲裁基准**只能**是服务端生成的 `server_updated_at`，不使用客户端时钟（C-06 关闭） |
| M-02 | F 级字段出现"双方都改"时，**一律**不合并；即使值恰好相同也算一次人工确认机会（值相同视为一致，走第一个分支，不产生冲突） |
| M-03 | 合并结果中 M 级字段一律由服务端重算后覆盖 |
| M-04 | `base_payload` 缺失时（如 v1.0 老客户端），退化为"仅允许单侧改动"的保守判定；双方都改即人工确认 |
| M-05 | 合并成功后，`base_version` 采用服务端 `version`，且**必须**写 `change_log` |

### 6.5 冲突状态机（客户端 + 服务端同一张表，B-18）

| 状态 | 所在端 | 进入条件 | 允许离开到 | 触发者 |
| --- | --- | --- | --- | --- |
| `none` | 两端 | 无冲突 | `conflict_pending` | push 返回 conflict |
| `conflict_pending` | 服务端 `sync_conflicts.status='open'`；客户端 `conflicts.status='open'` | push 判定为冲突 | `resolved_client` / `resolved_server` / `resolved_merged` / `dismissed` | 用户 resolve |
| `resolved_client` | 两端 | resolve with `resolution=client` | 终态 | 服务端应用客户端 payload |
| `resolved_server` | 两端 | resolve with `resolution=server` | 终态 | 服务端丢弃客户端变更 |
| `resolved_merged` | 两端 | resolve with `resolution=merged` | 终态 | 服务端应用手工合并 payload |
| `dismissed` | 两端 | 用户在 UI 选择"忽略（保留服务端）" | 终态 | 等价于 `resolved_server`，但留痕原因 |
| `expired` | 两端 | 保留期满 90 天且未解决 | 终态（服务端拒绝后续 resolve） | 清理任务 |

**转换规则**

| 从 | 到 | 条件 |
| --- | --- | --- |
| `none` | `conflict_pending` | push 产生 `conflict`（T3/T5/T7） |
| `conflict_pending` | `resolved_client` | `POST /sync/conflicts/{id}/resolve` 且 `resolution=client`、`base_version == server_version` |
| `conflict_pending` | `resolved_server` | 同上，`resolution=server` |
| `conflict_pending` | `resolved_merged` | 同上，`resolution=merged` |
| `conflict_pending` | `conflict_pending` | resolve 时 `base_version != server_version`（冲突已过期）→ 返回 `409 CONFLICT_STALE`，客户端**重新拉取**新冲突 |
| `conflict_pending` | `expired` | 超过保留期 |

> 终态不可回退。同一个 `entity_id` 在同一时刻最多一条 `status='open'` 的冲突（部分唯一索引保证）。

### 6.6 冲突解决（B-05 / B-06）

**请求**

`POST /sync/conflicts/{conflict_id}/resolve`

```json
{
  "client_op_id": "0193a1c4-bbbb-7d31-9d5f-1a2b3c4d5e6f",
  "device_id": "0193a1c4-1111-7d31-9d5f-1a2b3c4d5e6f",
  "resolution": "client",
  "base_version": 5,
  "payload": null,
  "note": "金额以手机端为准"
}
```

| 字段 | 必需 | 说明 |
| --- | --- | --- |
| `client_op_id` | 是 | 幂等键；同一 `client_op_id` 重复提交返回首次结果 |
| `device_id` | 是 | 与 `X-Device-Id` 一致 |
| `resolution` | 是 | `client` / `server` / `merged` |
| `base_version` | 是 | 客户端看到的冲突对象 `server_version`；不等于服务端当前 `version` 时返回 `409 CONFLICT_STALE` |
| `payload` | `client`/`merged` 时必需 | 完整实体快照（不是 diff） |
| `note` | 否 | 用户备注，仅留痕，不同步给其他设备 |

**响应 `200`**

```json
{
  "data": {
    "conflict_id": "0193a1c4-8888-7d31-9d5f-1a2b3c4d5e6f",
    "status": "resolved_client",
    "resolution": "client",
    "entity": "transaction",
    "entity_id": "0193a1c4-7777-7d31-9d5f-1a2b3c4d5e6f",
    "authoritative_payload": { "id": "…", "amount_minor": 1250, "version": 6 },
    "version": 6,
    "server_seq": 10425,
    "server_updated_at": "2026-12-08T04:02:11Z",
    "resolved_at": "2026-12-08T04:02:11Z",
    "idempotent_replay": false
  },
  "meta": { "request_id": "…" }
}
```

**强制规则（解决 B-05/B-06：resolve 必须返回权威数据且产生可同步变更）**

| ID | 规则 |
| --- | --- |
| R-01 | `resolution=client` / `merged`：服务端以 `payload` 写库，`version+1`，**写 `change_log`**，返回 `authoritative_payload` + 新 `version` + `server_seq` |
| R-02 | `resolution=server`：服务端**不做业务写入**，但**必须**写一条 `change_log`（`operation='conflict_resolved'` 不写业务 payload；此处写 `operation='upsert'` 携带服务端当前快照）以保证其他设备的客户端 `conflicts` 镜像同步关闭 |
| R-03 | 响应中 `version` / `server_seq` / `authoritative_payload` 三者必有；客户端必须用 `authoritative_payload` **覆盖**本地记录（含 `sync_base_version`），不得只用响应码推进 |
| R-04 | 本地 `conflicts` 镜像的关闭状态通过 **pull** 获取（服务端 `sync_conflicts` 的变更也写 `change_log`，`entity='conflict'`），不依赖 resolve 响应到达；resolve 响应到达时可直接先行关闭 |
| R-05 | 解决动作本身幂等：同一 `client_op_id` 重复提交返回首次结果（`idempotent_replay=true`） |
| R-06 | 解决期间实体处于 `conflict_pending`，其他 op 返回 `ENTITY_CONFLICT_PENDING`；解决后自动恢复 |

### 6.7 冲突记录的同步模型（B-11）

| 端 | 表 | 权威性 | 同步方式 |
| --- | --- | --- | --- |
| 服务端 | `sync_conflicts` | 权威 | 每次新建/关闭都写 `change_log`（`entity='conflict'`），通过 pull 下发 |
| 客户端 | `conflicts` | 镜像（只读派生） | 只能由 pull 写入/关闭；用户操作只调 `POST /resolve` |

- 客户端**不产生**冲突记录作为同步源；客户端生成的"候选"只在内存/UI 中存在。
- `change_log.payload` 中的 conflict 快照**不含** `local_payload` 的完整原文（可能含备注明文），只含 `conflict_id`、`entity`、`entity_id`、`status`、`server_version`。
- 各设备看到的是同一份冲突列表（多设备同时看到同一冲突），因此必须做**解决幂等**（R-05）与 `CONFLICT_STALE` 保护。

## 7. 首次同步（Bootstrap）

### 7.1 请求

`GET /sync/bootstrap?page=1&page_size=500`

### 7.2 响应

```json
{
  "data": {
    "snapshot_cursor": 10460,
    "page": 1,
    "page_size": 500,
    "has_more": true,
    "accounts":   [ { "id": "…", "version": 3, "server_updated_at": "…", "…": "…" } ],
    "categories": [ ],
    "transactions": [ ],
    "transfers": [ ],
    "budgets": [ ],
    "conflicts_open": [ { "conflict_id": "…", "entity": "transaction", "entity_id": "…", "server_version": 5 } ]
  },
  "meta": { "request_id": "…" }
}
```

**强制规则**

| ID | 规则 |
| --- | --- |
| B-01 | `snapshot_cursor` 是**本页开始时**读取到的 `change_log` 最大 seq；客户端必须在拉完**全部页**之后才把 `sync_state.cursor` 设为第一页返回的 `snapshot_cursor`，然后继续 pull |
| B-02 | bootstrap 只下发未删除记录；墓碑只在 `change_log` 中，供增量拉取 |
| B-03 | 客户端在**单事务**中清空业务表并写入本页数据；分页期间已有本地数据的处理见 §8.3 |
| B-04 | 若本地存在 `state='pending'` 的 outbox，bootstrap **不得**清空这些实体在本地的待推送版本，必须走 §8 合并流程 |
| B-05 | bootstrap 支持 `If-None-Match` 与 `ETag`（可选优化，PHASE-15 评估） |

## 8. 匿名离线用户与登录合并（B-16）

### 8.1 匿名用户身份

| 项 | 规则 |
| --- | --- |
| 本地匿名标识 | `app_settings.local_user_uuid`（UUIDv7，首次启动生成，永不变更） |
| 本地数据归属 | 所有本地业务表 `user_id` 写 `local_user_uuid`（TEXT，非 NULL） |
| 数据库层 `user_id` | 客户端业务表**统一**存 TEXT：匿名期为 `local_user_uuid`，登录后**批量改写**为账号 UUID 字符串 |
| 令牌 | 匿名期无令牌，不发起任何网络请求 |
| 与账号合并 | 见 §8.3 |

> 目的：让本地表结构在匿名/登录两态一致，避免"user_id 可空"导致索引与外键语义分裂。

### 8.2 服务端 user_id 类型

- 服务端 `users.id` 为 `uuid`；业务表 `user_id` 为 `uuid`。
- 客户端匿名 UUID 是**客户端本地标识**，永远不作为服务端 `users.id` 使用。

### 8.3 登录/注册后的合并流程

```
1. 用户登录/注册成功 -> 获得 access_token、账号 user_id、device_id
2. 客户端进入 MIGRATING 状态（同步暂停）
3. pull bootstrap 获取云端全量（分页），写入业务表：
   - 若本地某实体 id 在云端也存在：保留云端版本，本地版本进入第 4 步转为 outbox 的三向合并
   - 若云端不存在：直接写入
4. 把本地匿名数据转换为 outbox op：
   a. 扫描本地业务表（user_id == local_user_uuid）
   b. 对每条记录生成 upsert op：
      - base_version = 该实体在 bootstrap 结果中的 version（若云端有）否则 0
      - base_payload  = bootstrap 结果中的云端快照（若云端有）否则 null
      - payload       = 本地记录快照（user_id 改写为账号 id）
   c. 依赖顺序推送：categories -> accounts -> transactions -> transfers -> budgets
5. 批量改写本地 user_id = 账号 id（同一事务内完成 4 与 5 的本地部分）
6. 清空 sync_state.cursor，设为 bootstrap 的 snapshot_cursor
7. 进入正常 push/pull；MIGRATING -> idle
```

| ID | 规则 |
| --- | --- |
| A-01 | 合并期间 UI 只读，禁止新写入（避免边迁移边写入导致漏推） |
| A-02 | 同一个 `local_user_uuid` 重复登录同一账号：若 outbox 仍有 pending，继续推送；已推送的不会重复（幂等键不变） |
| A-03 | 登录**另一个账号**时，若本地 `user_id` 已是账号 A：必须先清空本地业务表或将数据重新归属；MVP 规定**一个设备同一时间只属于一个账号**，切换账号需"导出→清空→登录 B"，并从 `OPEN_QUESTIONS Q-11` 约束 |
| A-04 | 实体 id 冲突（本地 id 恰好在云端已存在且内容不同）：按 §6.3 T3 三向合并处理，`base_payload` 为云端快照 |
| A-05 | 唯一约束冲突（同名分类/账户）：`rejected UNIQUE_CONFLICT`，客户端改名追加"(2)"重试一次，仍失败则 `failed_visible` 并提示用户 |
| A-06 | 外键缺失（如交易引用的分类尚未推送成功）：`rejected DEPENDENCY_FAILED`，客户端把该 op 推迟到下一批（最多 3 轮），仍失败则 `failed_visible` |
| A-07 | 合并失败（网络中断）时保持 `MIGRATING`，可重入；禁止半途退出后重复生成 op（依据 outbox 幂等键） |

## 9. 删除传播

| ID | 规则 |
| --- | --- |
| D-01 | 删除 = 软删除（`payload.deleted_at` 非空），`operation` 标为 `delete`（语义别名，服务端处理等价于带 `deleted_at` 的 upsert） |
| D-02 | 不做物理删除，避免"删除后又出现"的幽灵数据 |
| D-03 | 删除账户前必须无引用（服务端校验），否则 `ENTITY_IN_USE`；客户端优先引导归档 |
| D-04 | 删除转账需在同一事务内软删除其 `fee_transaction_id` 指向的手续费交易，并各自写 `change_log`（两条） |
| D-05 | 恢复 = upsert 且 `deleted_at=null`，**必须**携带 `base_version`（等于删除后的 version），且 `restore_epoch+1` |
| D-06 | 恢复后该实体的 `refunded_minor` 由服务端按现存未删除退款重算 |
| D-07 | 回收站"清空"只做本地列表隐藏，不做服务端物理删除 |

## 10. 网络恢复与调度

| 触发 | 行为 |
| --- | --- |
| 应用启动 | 已登录时异步 pull，不阻塞 UI |
| 本地写入后 | 防抖 500 ms 触发 push |
| 前台定时 | 每 5 分钟 pull 一次 |
| 网络恢复 | 监听连接状态，立即 push + pull |
| 手动 | 设置页"立即同步" |
| 后台（P1） | WorkManager 周期同步（Q-06，MVP 不做） |

## 11. 同步层安全与校验

| 项 | 要求 |
| --- | --- |
| 身份 | `user_id` 只来自令牌，忽略 payload 中的 `user_id` |
| 实体归属 | 每个 op 校验实体 `user_id`，不符 → `rejected: NOT_FOUND` |
| 载荷大小 | 单 op ≤ 64 KB，批量 ≤ 1 MB，超出 `413 PAYLOAD_TOO_LARGE` |
| 字段白名单 | 未知字段 → `VALIDATION_ERROR` |
| 金额校验 | 复用 ACCOUNTING_RULES，服务端二次校验 |
| 设备一致 | `body.device_id` 必须等于 `X-Device-Id` |
| 时区字段 | `occurred_tz` 必须是 IANA 名称且服务端可识别（D-09 决策） |
| 币种（D / B-币种） | MVP 只接受 `currency='CNY'` 且 `currency_scale=2`，否则 `CURRENCY_NOT_SUPPORTED(400)` |

### 11.5 设备被撤销后的待同步数据（审查要求场景 10）

| 步骤 | 规则 |
| --- | --- |
| 1 | 服务端撤销设备 → 该设备后续所有请求返回 `403 DEVICE_REVOKED` |
| 2 | 客户端收到 `DEVICE_REVOKED` → 同步状态 `suspended`，**保留 outbox 不删除** |
| 3 | 本地数据保持可读可写（离线优先），新增写入继续入 outbox |
| 4 | UI 全局横幅提示"本设备已被移除，数据仍在本机；可导出或重新登录" |
| 5 | 用户重新登录 → 若为同一账号，设备 id 变化 → outbox 的 `device_id` 字段批量改写为新设备 id 后继续推送 |
| 6 | 用户选择不登录 → 提供"导出 JSON"与"清除本地数据"（SECURITY §8） |
| 7 | **禁止**在 `suspended` 状态下静默丢弃 outbox |

## 12. 同步状态机

### 12.1 客户端 SyncRunner 状态机

```
idle
  --(有 pending op | 定时触发 | 网络恢复 | 手动)--> running
running
  --(push 全部 applied 且 pull 完成)--> idle
  --(网络错误 / 5xx)--> backoff --(退避到期)--> running
  --(429)--> backoff(Retry-After) --> running
  --(401 且刷新成功)--> running
  --(401 且刷新失败)--> suspended
  --(403 DEVICE_REVOKED)--> suspended
  --(存在 conflict / rejected)--> idle_with_errors
  --(MIGRATING 结束)--> idle
idle_with_errors
  --(用户处理完冲突与失败项)--> idle
suspended
  --(用户重新登录成功)--> idle
backoff
  --(退避到期)--> running
```

| ID | 规则 |
| --- | --- |
| SM-01 | 任何时刻最多一个 SyncRunner 实例（进程内互斥 + `sync_state.runner_lock` 文件锁，Windows 多实例保护） |
| SM-02 | push 与 pull 串行；一次 `running` 周期内固定顺序：`push → pull` |
| SM-03 | 状态与 `last_success_at`、`pending_count`、`error_count`、`conflict_count` 一并暴露给 UI |
| SM-04 | `suspended` 不自动恢复，必须由用户操作触发 |

### 12.2 并发令牌刷新（C 类前置解决）

| ID | 规则 |
| --- | --- |
| TK-01 | 同一进程内所有并发 401 共享**同一次**刷新请求（单飞/mutex），避免 refresh token 旋转链竞态 |
| TK-02 | 刷新成功后，所有挂起请求重放一次；重放仍 401 → `suspended` |
| TK-03 | `TOKEN_REUSE_DETECTED` → 立即清空本地令牌、`suspended`、提示重新登录；**不重试** |
| TK-04 | 刷新请求本身也要经过设备校验；`refresh_token` 只从安全存储读取 |

## 13. 测试要求（PHASE-15 验收清单）

| ID | 用例 | 期望结果 | 场景来源 |
| --- | --- | --- | --- |
| SY-T1 | 双端各写 100 条并交替修改，pull 完成后比对数据哈希 | 一致 | 审查场景① |
| SY-T2 | 同一批 op 重复推送 10 次（含 `batch_id` 与 `client_op_id` 均相同） | 数据不变，`idempotent_replay=true` | 场景⑥ |
| SY-T3 | 推送中途断网，恢复后重放 | 无重复、无丢失 | 场景⑥ |
| SY-T4 | **双端同时修改金额**：两端修改同一交易金额（F 级字段） | 产生 `conflict`，`conflict_kind='field'`，不静默覆盖 | 场景② |
| SY-T5 | **一端删除、一端修改**：一端删除、另一端修改 | `conflict_kind='delete_vs_update'`，服务端保持未删除 | 场景③ |
| SY-T6 | 新设备 bootstrap 后增量 pull | 与源设备一致 | — |
| SY-T7 | 游标过期（`change_log` 已清理） | `410 CURSOR_EXPIRED`，客户端自动 bootstrap | — |
| SY-T8 | 本地 300 条离线数据合并登录 | 全部上传，无重复，依赖顺序正确 | 场景⑨ |
| SY-T9 | 转账删除级联手续费交易 | 两端一致，两条 `change_log` | — |
| SY-T10 | 客户端时钟偏移 3 天 | 不影响版本判定与 LWW（基于 `version` 与 `server_updated_at`） | — |
| SY-T11 | 2000 条数据分页拉取 | 正确分页，无内存峰值异常 | — |
| SY-T12 | 冲突解决后再次同步 | 两端一致，冲突关闭（含另一设备通过 pull 收到关闭） | 场景⑦ |
| **SY-T13** | **双端同时新增（不同 id）** | 两端最终都有两条，无冲突 | 场景① |
| **SY-T14** | **删除后恢复（同一设备）** | 恢复成功，`restore_epoch+1`，不被折叠成永久删除 | 场景④ |
| SY-T15 | **连续编辑后离线上传**：连续编辑 5 次后离线统一上传 | 折叠为 1 条，`base_version`/`base_payload` 为最早基线，最终值正确 | 场景⑤ |
| SY-T16 | **网络超时重复上传**：服务端已写入但客户端未收到响应，随后重推 | 幂等命中，`version` 不重复 +1 | 场景⑥ |
| SY-T17 | **多设备同时同步 / 设备重装**：两台设备 + 一台设备重装并使用同一设备 id | 重装设备能收到自己的历史写入（验证 PL-06） | 场景⑧ |
| **SY-T18** | **匿名用户登录合并（含中途断网重入）** | 合并可重入，无重复 op | 场景⑨ |
| **SY-T19** | **设备被撤销后 pending 数据保留并可重新登录推送** | 无丢失（§11.5） | 场景⑩ |
| **SY-T20** | **冲突记录 `expired` 后 resolve** | `409 CONFLICT_STALE` 或 `410`，客户端重新拉取 | — |
| **SY-T21** | **`IDEMPOTENCY_MISMATCH`**（同 op_id 不同 payload） | `rejected`，不写入 | O-11 |
| **SY-T22** | **pull 期间本地有 pending 变更** | 本地记录不被覆盖（PL-07） | — |

## 14. 已关闭 / 已移除项

| 项 | 处理 |
| --- | --- |
| `client_seq` | **删除**（无定义、与服务端 seq 混淆），由 `batch_id` + `outbox.id` 取代 |
| `next_push_hint` | **删除**（v1.0 无定义），拉取进度由 `next_cursor` / `has_more` 表达 |
| `server_seq` 混称 | 统一为 `change_log.seq`；API 响应字段名保留 `server_seq` 但**只在** push/pull 响应中表示该变更的 seq |
| "跳过自身回放"优化 | **取消**（PL-06） |
| `updated_at` 作 LWW 基准 | **取消**，改用 `server_updated_at`（M-01） |
| 本地 `version` 自增 | **取消**（V-01） |

## 15. 待确认

- Q-06：Android 后台同步（WorkManager）是否纳入 MVP —— 决策：MVP 不做，P1 评估。
- Q-07：金额字段冲突是否允许自动解决 —— **已关闭**，答案：不允许（D-02）。
- Q-11：单设备多账号切换策略（A-03 暂定"导出→清空→登录"），待 PHASE-13 前确认。
