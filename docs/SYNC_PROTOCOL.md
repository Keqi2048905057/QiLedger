# Ledger 同步协议（SYNC_PROTOCOL）

| 项目 | 内容 |
| --- | --- |
| 版本 | v1.0（初稿，待 PHASE-04 冻结） |
| 权威性 | PHASE-15 的实现必须与本文档逐条对应；任何偏离必须先改本文件 |
| 关联 | ARCHITECTURE 第 5 节、DATABASE 3.9/3.10/3.11/4.1-4.3、API_SPEC 第 4 节、ACCOUNTING_RULES INV-06 |

---

## 1. 目标与场景

| 场景 | 要求 |
| --- | --- |
| 离线新增/编辑/删除 | 本地立即生效，联网后自动推送 |
| 多设备交替写入 | 最终一致，无静默丢数据 |
| 重复推送（弱网重试） | 幂等，不产生重复记录 |
| 推送时服务端已被他端修改 | 检测版本冲突，按策略处理并留痕 |
| 删除传播 | 软删除同步到所有设备 |
| 首次同步 | 新设备全量 bootstrap 后进入增量 |
| 网络恢复 | 退避重试、有序重放、失败可见 |

## 2. 核心机制总览

| 机制 | 设计 |
| --- | --- |
| Outbox | 客户端本地表，与业务写入同事务 |
| 游标 | 服务端 change_log.seq 作为客户端 sync_state.cursor |
| 幂等键 | client_op_id（UUIDv7），服务端主键 (user_id, client_op_id) |
| 版本检测 | 记录级 version，推送携带 base_version |
| 变更下发 | payload 为完整快照，客户端直接 upsert |
| 冲突记录 | sync_conflicts（服务端）+ conflicts（客户端） |
| 传输 | HTTPS + JSON，单次批量不超过 200 op 且不超过 1MB |

## 3. Outbox 设计

### 3.1 入队规则

客户端假想代码（示意，非最终实现）：

```dart
await db.transaction(() async {
  // 1) 业务写入（同事务）
  await dao.upsertTransaction(entity);          // version + 1
  // 2) 出站记录（同事务）
  await outboxDao.enqueue(OutboxOp(
    clientOpId: uuidV7(),
    entity: 'transaction',
    entityId: entity.id,
    operation: 'upsert',                         // 或 'delete'
    payload: entity.toSyncJson(),                // 完整快照
    baseVersion: entity.version - 1,             // 提交前的版本
    createdAt: nowUtcMillis(),
  ));
});
```

**强制规则**

| ID | 规则 |
| --- | --- |
| O-01 | 业务写入与 Outbox 入队必须在同一事务内 |
| O-02 | payload 为变更后完整快照，不做字段级 diff |
| O-03 | 同一 entity_id 连续修改可产生多条 outbox；发送前允许折叠为最新一条（删除优先） |
| O-04 | Outbox 按 id 自增顺序发送（FIFO），保证同一实体先后语义 |
| O-05 | 发送成功即删除对应 outbox 行 |
| O-06 | 冲突项从 outbox 移出，写入 conflicts 表，并删除 outbox 行 |

### 3.2 重试与退避

| 重试次数 | 等待（秒） |
| --- | --- |
| 1 | 2 |
| 2 | 5 |
| 3 | 15 |
| 4 | 60 |
| 5 | 300 |
| 6 及以上 | 停止自动重试，标记 blocked，UI 顶部横幅提示 |

- 4xx（除 429）不重试，进入失败可见队列（多为校验错误，需用户修正）。
- 401 触发令牌刷新；刷新失败则暂停同步并提示登录。
- 5xx 与网络错误走退避重试。

## 4. 推送流程（Push）

```
1. 取 outbox 中 next_retry_at <= now 的前 N(=100) 条
2. 可选折叠：同 entity_id 仅保留最后一条（DELETE 优先）
3. POST /sync/push { device_id, client_seq, ops:[...] }
4. 逐条处理结果：
   - applied  -> 删除 outbox 行；把本地记录 version 更新为服务端返回的 version
   - conflict -> 删除 outbox 行；写 conflicts 表；提示用户
   - rejected -> 删除 outbox 行；记录失败原因（如校验失败），UI 显示错误
5. 进入拉取阶段：GET /sync/pull?cursor=...
```

**服务端处理单条 op 的判定表**

| 条件 | 结果 |
| --- | --- |
| client_op_id 已处理过（幂等表命中） | 返回首次结果，meta.idempotent_replay = true |
| operation = upsert 且实体不存在 | 创建，version = 1，写 change_log |
| operation = upsert 且 base_version == 当前 version | 更新，version + 1，写 change_log |
| operation = upsert 且 base_version != 当前 version | 冲突，尝试自动合并（第 6 节）；成功则更新，失败则写 conflict |
| operation = upsert 且服务端已软删除、base_version 等于删除时版本 | 视为恢复（deleted_at 置 NULL），version + 1 |
| operation = delete 且 base_version == 当前 version | 软删除，version + 1 |
| operation = delete 且版本不符 | 冲突，按 6.4 的"删除优先"语义处理 |
| 实体归属其他用户或不存在 | rejected（NOT_FOUND，不暴露存在性） |

**事务边界**：一个 push 批次在单事务内处理全部 op；任一 op 触发数据库异常则整批回滚，客户端重试。

## 5. 拉取流程（Pull）

```
GET /sync/pull?cursor=<last_seq>&limit=200
-> { changes: [{seq, entity, entity_id, operation, version, payload}], next_cursor, has_more }
```

客户端应用逻辑（示意）：

```dart
for (final c in changes) {
  if (c.originDeviceId == myDeviceId) continue;        // 跳过自身回放（可配置）
  final local = await dao.find(c.entity, c.entityId);
  if (local == null || c.version > local.version) {
    await dao.upsertFromServer(c.payload);             // 直接覆盖为服务端快照
  } else if (c.version == local.version) {
    // 已一致，忽略
  } else {
    // 本地版本更高：本地仍有未推送变更，保留本地，由后续 push 处理
  }
}
await state.setCursor(nextCursor);                     // 仅在全部应用成功后推进
```

**规则**

| ID | 规则 |
| --- | --- |
| PL-01 | 游标只在应用成功后推进；应用失败保留原游标并整体回滚该页 |
| PL-02 | has_more = true 时继续拉取，单次同步最多连续 10 页，之后让出线程 |
| PL-03 | 推送与拉取不得并发修改同一记录；SyncRunner 内部串行化 push 与 pull |
| PL-04 | 新设备首次登录必须先 bootstrap，再进入 pull |
| PL-05 | change_log 保留 90 天；客户端 cursor 早于最小保留 seq 时返回 410 CURSOR_EXPIRED，客户端改走全量 bootstrap |

## 6. 冲突检测与处理

### 6.1 冲突定义

冲突 = 客户端提交的 base_version 与服务端当前 version 不一致，且自动合并失败。

### 6.2 字段分类

| 类别 | 字段 | 合并规则 |
| --- | --- | --- |
| 强一致字段 | amount_minor、opening_balance_minor、from_account_id、to_account_id、account_id、kind、related_transaction_id | 必须人工确认，禁止自动合并 |
| 弱一致字段 | note、remark、icon、color、sort_order、name | 比较服务端记录的时间戳，较晚者胜（LWW） |
| 结构性字段 | parent_id、category_id | 两侧都改且不同则人工确认 |

### 6.3 自动合并算法（MVP）

```
输入：base（客户端持有的原始版本快照）、local（本地新值）、remote（服务端当前值）

对每个字段 f：
  if local[f] == base[f]       -> 采用 remote[f]      （本地未改）
  elif remote[f] == base[f]    -> 采用 local[f]       （远端未改）
  else（双方都改了）：
     if f 属于弱一致字段 -> 比较服务端时间戳，取较晚者；时间戳相同则取 remote
     else                -> 记录字段级冲突

若无字段级冲突 -> 合并成功，以 base_version = remote.version 提交
否则           -> 创建 conflict 记录，等待用户处理
```

**仲裁基准**：一律以服务端写入时生成的 server_updated_at（服务端时钟）为准，不使用客户端时钟（对应 OPEN_QUESTIONS C-06）。

### 6.4 删除与修改冲突

| 情形 | 处理 |
| --- | --- |
| 本地删除 vs 远端修改 | 生成冲突记录，UI 提示"在另一台设备已被修改"；默认保留修改（防误删），用户可确认删除 |
| 本地修改 vs 远端删除 | 生成冲突记录；默认保留服务端删除状态，用户可从回收站恢复 |
| 双端删除 | 幂等，直接标记删除 |
| 本地删除 vs 远端已删除 | 幂等成功 |

### 6.5 冲突解决（用户操作）

```http
POST /sync/conflicts/{id}/resolve
{ "resolution": "client" | "server" | "merged", "payload": { ... } }
```

- client：以客户端 payload 覆盖，服务端 version + 1。
- server：丢弃客户端变更。
- merged：使用用户手工合并后的完整 payload。
- 解决后写 change_log，冲突记录置 resolved_at。
- 冲突解决本身也必须幂等（同一冲突重复提交返回首次结果）。

### 6.6 冲突留痕

- 服务端 sync_conflicts 保留不少于 90 天。
- 客户端 conflicts 在解决后保留元数据 30 天，供排查。

## 7. 首次同步（Bootstrap）

```
1. 登录成功 -> 获取 device_id（服务端注册或复用）
2. GET /sync/bootstrap?cursor=0&page_size=500
   -> 分页返回 accounts / categories / transactions / transfers / budgets（仅未删除记录）
3. 客户端在单事务中清空业务表并写入快照，同时记录 next_cursor
4. 进入增量模式（pull）
5. 若本地已有未登录数据，执行第 8 节的本地数据合并流程
```

说明：bootstrap 只下发未删除记录；已删除记录不会出现在新设备上，这正是预期行为（墓碑只需存在于 change_log 用于增量拉取）。

## 8. 未登录本地数据的合并上传

场景：用户先离线记账 300 条，然后注册/登录。

| 步骤 | 规则 |
| --- | --- |
| 1 | 将本地账户/分类/交易/转账/预算全部转换为 outbox 的 upsert op（base_version = 0） |
| 2 | 按依赖顺序推送：categories -> accounts -> transactions -> transfers -> budgets |
| 3 | 服务端对 base_version = 0 且实体不存在的情况直接创建 |
| 4 | 实体 id 冲突（概率极低）生成冲突记录 |
| 5 | 唯一约束冲突（如分类同名）不阻断：返回 UNIQUE_CONFLICT，客户端把该条改名为"名称(2)"后重试一次 |

**顺序依赖**：服务端对每个 op 校验外键存在性；缺失时返回 rejected: DEPENDENCY_FAILED，客户端把该 op 推迟到下一批。

## 9. 删除传播

| ID | 规则 |
| --- | --- |
| D-01 | 删除即软删除，等价于一次 upsert（payload 含 deleted_at），operation 可标为 delete |
| D-02 | 不做物理删除，避免"删除后又出现"的幽灵数据 |
| D-03 | 删除账户前必须无引用（服务端校验）；客户端优先引导归档 |
| D-04 | 删除转账需在同一事务内软删除其手续费交易 |
| D-05 | 回收站恢复 = upsert 且 deleted_at 置 NULL，version + 1 |

## 10. 网络恢复与调度

| 触发 | 行为 |
| --- | --- |
| 应用启动 | 已登录时异步触发一次 pull，不阻塞 UI |
| 本地写入后 | 防抖 500ms 触发 push |
| 前台定时 | 每 5 分钟 pull 一次 |
| 网络恢复 | 监听连接状态，立即触发 push + pull |
| 手动 | 设置页"立即同步" |
| 后台（P1） | WorkManager 周期同步 |

**串行化**：任何时刻最多一个 SyncRunner 实例（互斥锁 + 状态机 idle/running/error/suspended）。

## 11. 同步层安全与校验

| 项 | 要求 |
| --- | --- |
| 身份 | user_id 只来自令牌，忽略 payload 中的 user_id |
| 实体归属 | 每个 op 校验实体 user_id，不符则 rejected |
| 载荷大小 | 单 op 不超过 64KB，批量不超过 1MB，超出返回 413 |
| 字段白名单 | 未知字段拒绝（VALIDATION_ERROR），防止注入任意列 |
| 金额校验 | 复用 ACCOUNTING_RULES 的校验规则，服务端二次校验，不信任客户端 |
| 设备类型 | 不校验，Windows 与 Android 可互相推送 |

## 12. 同步状态机（客户端）

```
idle --(有 pending op 或定时触发)--> running
running --(全部成功且拉取完成)--> idle
running --(网络错误)--> backoff --> running
running --(401 且刷新成功)--> running
running --(401 且刷新失败)--> suspended（需重新登录）
running --(校验失败或冲突)--> idle_with_errors（UI 可见）
idle_with_errors --(用户处理完成)--> idle
```

UI 要求：设置页与全局横幅需显示 last_success_at、pending_count、error_count、conflict_count。

## 13. 测试要求（PHASE-15 验收清单）

| ID | 用例 | 期望结果 |
| --- | --- | --- |
| SY-T1 | 双端各写 100 条并交替修改，最终 pull 完成后比对数据哈希 | 一致 |
| SY-T2 | 同一批 op 重复推送 10 次 | 数据不变，响应标记 idempotent_replay |
| SY-T3 | 推送中途断网，恢复后重放 | 无重复、无丢失 |
| SY-T4 | 两端同时修改同一交易金额 | 产生冲突记录，不静默覆盖 |
| SY-T5 | 一端删除、另一端修改 | 产生冲突记录，按 6.4 语义处理 |
| SY-T6 | 新设备 bootstrap 后增量 pull | 与源设备一致 |
| SY-T7 | 游标过期（服务端已清理 change_log） | 返回 410，客户端自动 bootstrap |
| SY-T8 | 本地 300 条离线数据合并登录 | 全部上传，无重复 |
| SY-T9 | 转账删除级联手续费交易 | 两端一致 |
| SY-T10 | 客户端时钟偏移 3 天 | 不影响版本判定（基于 version 与 server_seq） |
| SY-T11 | 2000 条数据分页拉取 | 正确分页，无内存峰值异常 |
| SY-T12 | 冲突解决后再次同步 | 两端一致，冲突关闭 |

## 14. 待确认

- Q-06：Android 后台同步（WorkManager）是否纳入 MVP。
- Q-07：强一致字段冲突是否允许自动 LWW（当前建议：不允许）。
- Windows 多实例保护：建议使用单实例检测（文件锁），避免同一设备双进程写库。