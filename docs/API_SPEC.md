# Ledger API 规范（API_SPEC）

| 项目 | 内容 |
| --- | --- |
| 版本 | **v1.1（PHASE-00-R1 整改版）** |
| Base URL | `https://ledger.example.com/api/v1`（MVP **编译期内置**，用户不可配置，见 PRD FR-12-5） |
| 格式 | JSON（UTF-8）；时间 ISO-8601 UTC（`2026-12-08T03:21:00Z`）；本地日期 `YYYY-MM-DD` |
| 认证 | `Authorization: Bearer <access_token>` |
| 契约机器可读 | FastAPI 自动生成 OpenAPI 3.1（`/api/v1/openapi.json`），作为 Apifox 导入源 |
| 关联 | ARCHITECTURE、DATABASE v2.0、SYNC_PROTOCOL v2.0、PRD v1.1 |
| 整改依据 | 审查 B-05、B-13、B-14、B-15、B-24、E-03、E-05 |

> **v1.1 实质变化**
> 1. 所有写入实体统一携带 `occurred_at` + `occurred_local_date` + `occurred_tz` + `occurred_offset_minutes`（B-05）。
> 2. 所有响应实体统一携带 `version` + `server_updated_at`（B-13）。
> 3. `PATCH` 恢复语义统一为 `POST /{resource}/{id}/restore` 必须带 `base_version`（B-17）。
> 4. 删除 `client_seq`、`next_push_hint`，改用 `batch_id`/`next_cursor`/`has_more`（B-15）。
> 5. 新增完整的 conflicts 列表与 resolve 报文（B-05/B-06/B-14）。
> 6. 新增恢复、沿用统一错误码表（含 `TIME_ANCHOR_MISMATCH`、`CURRENCY_NOT_SUPPORTED`、`IDEMPOTENCY_MISMATCH`、`ENTITY_CONFLICT_PENDING`、`CONFLICT_STALE`、`AGGREGATE_OVERFLOW`、`FEE_INCONSISTENCY`）。
> 7. 设备管理端点归属明确（E-03）：`GET /devices`、`DELETE /devices/{device_id}` 实现在 PHASE-13。

---

## 1. 通用约定

### 1.1 请求头

| 头 | 必需 | 说明 |
| --- | --- | --- |
| `Authorization` | 除公开端点 | `Bearer <jwt>` |
| `X-Device-Id` | 登录后所有请求 | 设备 UUID；服务端校验归属 |
| `X-Request-Id` | 建议 | 客户端生成 UUID，用于链路追踪 |
| `Idempotency-Key` | 单个写接口可选 | 等价于 `client_op_id`；与 body 内 `client_op_id` 冲突时以 body 为准 |
| `Accept-Language` | 否 | MVP 仅 `zh-CN` |

### 1.2 成功响应包裹

```json
{ "data": { ... }, "meta": { "request_id": "..." } }
```

列表响应：

```json
{
  "data": [ ... ],
  "meta": { "request_id": "...", "page": 1, "page_size": 50, "total": 132, "has_next": true }
}
```

### 1.3 错误响应（统一模型）

```json
{
  "error": {
    "code": "REFUND_EXCEEDS_ORIGINAL",
    "message": "退款金额超过原交易可退余额",
    "details": { "available_minor": 1200, "requested_minor": 1500 },
    "trace_id": "…"
  }
}
```

| HTTP | 错误码 | 含义 | 引入 |
| --- | --- | --- | --- |
| 400 | `VALIDATION_ERROR` | 请求体字段非法 | v1.0 |
| 400 | `AMOUNT_INVALID` / `AMOUNT_OUT_OF_RANGE` | 金额非法/越界 | v1.0 |
| 400 | `AGGREGATE_OVERFLOW` | 聚合总额超出 int64 安全范围 | v1.1 |
| 400 | `TRANSFER_SAME_ACCOUNT` / `CURRENCY_MISMATCH` | 转账非法 | v1.0 |
| 400 | `TRANSFER_FROM_CREDIT_CARD_NOT_SUPPORTED` | 禁止从信用卡转出 | v1.0 |
| 400 | `REFUND_EXCEEDS_ORIGINAL` | 退款超额 | v1.0 |
| 400 | `CATEGORY_DEPTH_EXCEEDED` | 分类超过两级 | v1.0 |
| 400 | `CURRENCY_NOT_SUPPORTED` | MVP 仅 CNY / scale=2 | v1.1 |
| 400 | `TIME_ANCHOR_MISMATCH` | 日期锚点三字段不自洽 | v1.1 |
| 400 | `FEE_INCONSISTENCY` | `fee_minor` 与手续费交易金额不符 | v1.1 |
| 400 | `RESTORE_EPOCH_INVALID` | 恢复请求 `restore_epoch` 不合法 | v1.1 |
| 401 | `UNAUTHORIZED` / `TOKEN_EXPIRED` / `TOKEN_INVALID` | 认证失败 | v1.0 |
| 401 | `INVALID_CREDENTIALS` | 登录失败（不区分原因） | v1.0 |
| 401 | `TOKEN_REUSE_DETECTED` | Refresh 重放，整链撤销 | v1.0 |
| 403 | `FORBIDDEN` / `DEVICE_REVOKED` | 无权限 / 设备被移除 | v1.0 |
| 403 | `DEVICE_MISMATCH` | body `device_id` 与 `X-Device-Id` 不一致 | v1.1 |
| 404 | `NOT_FOUND` | 资源不存在（含跨用户，统一 404） | v1.0 |
| 409 | `VERSION_CONFLICT` | 版本冲突（REST 单条写接口） | v1.0 |
| 409 | `UNIQUE_CONFLICT` | 名称重复 | v1.0 |
| 409 | `EMAIL_EXISTS` | 邮箱已注册 | v1.0 |
| 409 | `TRANSACTION_HAS_REFUNDS` | 存在退款不可删 | v1.0 |
| 409 | `ENTITY_IN_USE` | 被引用不可删 | v1.0 |
| 409 | `CONFLICT_STALE` | 解决冲突时 `base_version` 已过期 | v1.1 |
| 409 | `IDEMPOTENCY_MISMATCH` | 同 op_id 不同 payload | v1.1 |
| 409 | `ENTITY_CONFLICT_PENDING` | 实体处于未解决冲突状态 | v1.1 |
| 410 | `CURSOR_EXPIRED` | 游标早于 `change_log` 保留期 | v1.0 |
| 413 | `PAYLOAD_TOO_LARGE` | 单 op > 64KB 或批 > 1MB | v1.1 |
| 422 | `DEPENDENCY_FAILED` | 依赖资源缺失 | v1.0 |
| 429 | `RATE_LIMITED` | 限流 | v1.0 |
| 500 | `INTERNAL_ERROR` | 服务端异常（不含堆栈） | v1.0 |
| 503 | `SERVICE_UNAVAILABLE` | 维护/依赖不可用 | v1.0 |

### 1.4 分页规范

| 参数 | 默认 | 范围 | 说明 |
| --- | --- | --- | --- |
| `page` | 1 | ≥1 | 列表型 API |
| `page_size` | 50 | 1–200 | |
| `cursor` | — | — | **仅**同步 pull 使用（`change_log.seq`） |
| `sort` | `occurred_at:desc` | 白名单字段 | |

> 分页（page）与游标（cursor）是两套机制，**禁止混用**。

### 1.5 时间与金额

- 请求/响应绝对时间：ISO-8601 UTC 字符串（`...Z`）。
- **本地日期锚点（强制）**：凡带 `occurred_at` 的实体，必须同时携带

| 字段 | 类型 | 说明 |
| --- | --- | --- |
| `occurred_at` | string | UTC 绝对时刻 |
| `occurred_local_date` | string `YYYY-MM-DD` | 本地账务日期，写入后固化 |
| `occurred_tz` | string | IANA 时区名（如 `Asia/Shanghai`） |
| `occurred_offset_minutes` | integer | −840 ~ 840 |

  服务端校验 `occurred_local_date == date(occurred_at + offset)`，不符返回 `400 TIME_ANCHOR_MISMATCH`。

- 金额：整数（最小单位），字段名 `*_minor`。禁止字符串小数。
- 币种：`currency`（MVP 只能 `CNY`）+ `currency_scale`（MVP 只能 `2`）。
- 查询时间范围：`occurred_from`（含）、`occurred_to`（不含），格式 `YYYY-MM-DD`（本地日期口径）。

### 1.6 幂等

所有 `POST/PATCH/DELETE` 业务写接口支持 `Idempotency-Key`（或请求体 `client_op_id`）。同 key 重复请求返回首次结果（原状态码），并附 `meta.idempotent_replay: true`。同 key 但 payload 哈希不同 → `409 IDEMPOTENCY_MISMATCH`。

### 1.7 实体公共字段（所有业务实体响应必含）

| 字段 | 类型 | 说明 |
| --- | --- | --- |
| `id` | string | UUIDv7 |
| `version` | integer | **服务端版本**，每次成功写入 +1 |
| `server_updated_at` | string | **服务端**写入时间，LWW 唯一仲裁基准 |
| `created_at` / `updated_at` | string | |
| `deleted_at` | string \| null | 软删除 |

---

## 2. 认证 API

### 2.1 POST /auth/register

请求：

```json
{
  "email": "user@example.com",
  "password": "P@ssw0rd1",
  "display_name": "小明",
  "time_zone": "Asia/Shanghai",
  "device": { "name": "Xiaomi 14", "platform": "android" }
}
```

> **邮箱只做格式校验，MVP 不发送验证邮件**（PRD FR-10-1 / E-06）。

响应 `201`：

```json
{ "data": {
    "user": { "id": "uuid", "email": "user@example.com", "display_name": "小明", "time_zone": "Asia/Shanghai" },
    "device": { "id": "uuid" },
    "access_token": "jwt", "token_type": "Bearer", "expires_in": 900,
    "refresh_token": "opaque-string"
} }
```

错误：`EMAIL_EXISTS(409)`、`VALIDATION_ERROR(400)`（密码强度/邮箱格式）。

### 2.2 POST /auth/login

请求：`{ "email": "...", "password": "...", "device": { "id": "可选，已注册设备", "name": "...", "platform": "windows" } }`

响应 `200`：同 register。错误：`INVALID_CREDENTIALS(401)`、`ACCOUNT_DISABLED(403)`、`RATE_LIMITED(429)`。

### 2.3 POST /auth/refresh

请求：`{ "refresh_token": "...", "device_id": "uuid" }`

响应 `200`：新的 `access_token` + **旋转后的** `refresh_token`（旧 token 立即失效；检测到重放 → 撤销整条链并 `401 TOKEN_REUSE_DETECTED`）。

### 2.4 POST /auth/logout

请求：`{ "refresh_token": "..." }` → `204`。

### 2.5 GET /users/me

→ `{ id, email, display_name, time_zone, locale, created_at }`

### 2.6 PATCH /users/me

更新 `display_name` / `time_zone` / `locale` / `password`（需 `current_password`）。
> `time_zone` 是**服务端统一时区真值源**（DATABASE §3.1）；修改后只影响后续写入与展示，**不**重算历史 `occurred_local_date`。

### 2.7 GET /devices（设备列表，E-03）

响应 `200`：

```json
{ "data": [
    { "id": "uuid", "name": "Xiaomi 14", "platform": "android", "app_version": "1.0.3",
      "last_seen_at": "2026-12-08T03:00:00Z", "revoked_at": null, "is_current": true },
    { "id": "uuid", "name": "DESKTOP-01", "platform": "windows", "app_version": "1.0.3",
      "last_seen_at": "2026-12-07T19:20:00Z", "revoked_at": null, "is_current": false }
] }
```

### 2.8 DELETE /devices/{device_id}（远程移除，E-03）

撤销该设备全部会话 → `204`。
- 撤销当前设备自身 → 允许，但客户端随后进入 `suspended`。
- 被撤销设备后续请求 → `403 DEVICE_REVOKED`。
- 客户端保留本地数据与 Outbox（SYNC_PROTOCOL §11.5）。

---

## 3. 业务 API（资源 CRUD 模式）

| 方法 | 路径 | 说明 |
| --- | --- | --- |
| GET | `/{resource}` | 列表（分页、筛选，`include_deleted=false` 默认） |
| GET | `/{resource}/{id}` | 详情 |
| POST | `/{resource}` | 创建（`client_op_id` 必填） |
| PATCH | `/{resource}/{id}` | 更新（`base_version` 必填） |
| DELETE | `/{resource}/{id}` | 软删除（`base_version` 必填） |
| POST | `/{resource}/{id}/restore` | 从回收站恢复（`base_version` + `restore_epoch` 必填，B-17） |

### 3.1 /accounts

`POST` 请求体：

```json
{
  "client_op_id": "uuid",
  "name": "招商银行",
  "kind": "debit_card",
  "currency": "CNY",
  "currency_scale": 2,
  "opening_balance_minor": 500000,
  "icon": "bank",
  "color": "#1E88E5",
  "sort_order": 10,
  "include_in_net_worth": true,
  "remark": "",
  "credit_limit_minor": null,
  "statement_day": null,
  "repayment_day": null
}
```

响应 `201`：`{ "data": { ...account, "version": 1, "server_updated_at": "…", "created_at": "…", "updated_at": "…" } }`

列表筛选：`include_archived=true|false`（默认 false）、`kind=credit_card`。

`GET /accounts/{id}/summary` →

```json
{ "data": {
    "balance_minor": -300000,
    "month_income_minor": 0,
    "month_expense_minor": 300000,
    "owed_minor": 300000,
    "available_credit_minor": 700000,
    "overpaid_minor": 0,
    "currency": "CNY",
    "currency_scale": 2,
    "as_of_local_date": "2026-12-08"
} }
```

> `owed_minor = max(0, -balance)`；`available_credit_minor = credit_limit_minor + balance`（仅信用卡，其他账户返回 null）；`overpaid_minor = max(0, balance)`（仅负债类）。三者口径见 ACCOUNTING_RULES §0 / §2。

### 3.2 /categories

`POST`：

```json
{ "client_op_id": "uuid", "name": "餐饮", "kind": "expense", "parent_id": null,
  "icon": "restaurant", "color": "#FF7043", "sort_order": 1 }
```

约束：`parent_id` 指向的父分类必须同 `kind` 且 `parent_id = null`，否则 `CATEGORY_DEPTH_EXCEEDED`。
`GET /categories?kind=expense&include_system=true` 返回含系统分类。

### 3.3 /transactions

`POST`（收入/支出）：

```json
{
  "client_op_id": "uuid",
  "kind": "expense",
  "amount_minor": 1250,
  "account_id": "uuid",
  "category_id": "uuid",
  "occurred_at": "2026-12-08T01:00:00Z",
  "occurred_local_date": "2026-12-08",
  "occurred_tz": "Asia/Shanghai",
  "occurred_offset_minutes": 480,
  "currency": "CNY",
  "currency_scale": 2,
  "note": "早餐"
}
```

`POST /transactions`（退款）：

```json
{
  "client_op_id": "uuid",
  "kind": "refund",
  "amount_minor": 19900,
  "account_id": "uuid",
  "related_transaction_id": "uuid",
  "occurred_at": "2026-12-08T02:00:00Z",
  "occurred_local_date": "2026-12-08",
  "occurred_tz": "Asia/Shanghai",
  "occurred_offset_minutes": 480,
  "currency": "CNY",
  "currency_scale": 2,
  "note": "退货"
}
```

> **`refunded_minor` 不在请求体中**：它是派生缓存，由服务端按未删除退款重算（ACCOUNTING_RULES R-RF-05 / INV-09）。

`GET /transactions?occurred_from=2026-12-01&occurred_to=2027-01-01&account_id=&category_id=&kind=&q=&include_deleted=false&page=1&page_size=50`

`GET /transactions/{id}` 返回含 `refunded_minor`、`refunds: [{id, amount_minor, occurred_at, occurred_local_date}]`。

`DELETE /transactions/{id}` 若存在未删除退款 → `409 TRANSACTION_HAS_REFUNDS`。

`POST /transactions/{id}/restore`：

```json
{ "client_op_id": "uuid", "base_version": 7, "restore_epoch": 1 }
```

### 3.4 /transfers

`POST`：

```json
{
  "client_op_id": "uuid",
  "from_account_id": "uuid",
  "to_account_id": "uuid",
  "amount_minor": 800000,
  "fee_minor": 0,
  "fee_category_id": null,
  "occurred_at": "2026-12-08T03:00:00Z",
  "occurred_local_date": "2026-12-08",
  "occurred_tz": "Asia/Shanghai",
  "occurred_offset_minutes": 480,
  "currency": "CNY",
  "currency_scale": 2,
  "note": "工资转入支付宝"
}
```

> `fee_minor > 0` 时服务端在同一事务内生成手续费 `expense` 交易，并回填 `fee_transaction_id`；响应中返回 `fee_transaction_id` 与 `fee_minor`，二者必须自洽（ACCOUNTING_RULES INV-10）。
>
> **请求专用字段说明**：`fee_category_id` **不是** `transfers` 表的列——它是"请把手续费归到这个分类"的入参，服务端用它创建手续费交易（写入 `transactions.category_id`），随后只在响应中回传 `fee_transaction_id`。

### 3.4.1 DTO 专用字段（不在数据库列中）

| 字段 | 出现位置 | 性质 |
| --- | --- | --- |
| `owed_minor` / `available_credit_minor` / `overpaid_minor` | `GET /accounts/{id}/summary` | **派生值**（ACCOUNTING_RULES §0 派生表），只读 |
| `month_income_minor` / `month_expense_minor` | 同上 | 派生统计值 |
| `as_of_local_date` | 同上 | 计算基准（本地日期） |
| `authoritative_payload` | `POST /sync/conflicts/{id}/resolve` 响应 | 解决后的权威快照（**必须**用它覆盖本地） |
| `idempotent_replay` | 各写接口 `meta` | 幂等回放标记 |
| `is_current` | `GET /devices` | 服务端按 `X-Device-Id` 计算 |
| `available_minor` / `requested_minor` | 错误 `details` | 错误上下文数值 |
| `fee_category_id` | `POST /transfers` 请求 | 手续费分类入参，非列 |

> **校验规则**：上述字段**不得**出现在 `DATABASE.md` 的表列清单里；反之表列也**不得**被遗漏在 API 定义中。`scripts/check_consistency.ps1` 的 `6.fields` 组按此白名单校验。

`GET /transfers` 同列表规范。

**信用卡还款**（FR-13）复用本端点：`to_account_id` 为信用卡账户，`from_account_id` 必须为资产类账户。

### 3.5 /budgets

`POST`：`{ "client_op_id", "period": "monthly", "period_start": "2026-12-01", "category_id": null, "amount_minor": 300000, "currency": "CNY", "currency_scale": 2 }`

`GET /budgets/status?period_start=2026-12-01` → 每个预算的 `spent_minor`、`remaining_minor`、`percent`（规则见 ACCOUNTING_RULES §7）。

### 3.6 /stats

| 端点 | 说明 |
| --- | --- |
| `GET /stats/summary?from=YYYY-MM-DD&to=YYYY-MM-DD` | 收入、支出、结余、净资产（本地日期口径，不用 `tz` 参数） |
| `GET /stats/by-category?from=&to=&kind=expense` | 分类聚合 |
| `GET /stats/trend?from=&to=&granularity=day\|week\|month` | 时间序列（`week_start` 读取 `users` 设置） |
| `GET /stats/by-account?from=&to=` | 账户维度 |

> 统计端点用于**多端一致校验**（PHASE-17），客户端 UI 仍以本地计算为主。

### 3.7 /export · /import

| 端点 | 说明 |
| --- | --- |
| `GET /export/json?include=all` | 全量 JSON（含 `schema_version`） |
| `GET /export/csv?kind=expense` | CSV（UTF-8 BOM） |
| `POST /import/json` | 上传导入，返回 `{ imported, skipped, errors[] }`，单事务 |

---

## 4. 同步 API（权威定义见 SYNC_PROTOCOL v2.0）

| 方法 | 路径 | 说明 |
| --- | --- | --- |
| POST | `/sync/push` | 批量提交本地变更（幂等） |
| GET | `/sync/pull?cursor=&limit=200` | 增量拉取（`cursor = change_log.seq`） |
| GET | `/sync/bootstrap?page=1&page_size=500` | 全量快照分页 |
| GET | `/sync/conflicts?status=open&page=1&page_size=50` | 未解决冲突列表 |
| POST | `/sync/conflicts/{conflict_id}/resolve` | 提交解决方案 |

> 本节仅摘要；**字段级权威定义**在 `docs/SYNC_PROTOCOL.md` §4（push）、§5（pull）、§6.6（resolve）、§7（bootstrap）。两处若不一致，以 SYNC_PROTOCOL 为准并立即修正本文件。

### 4.1 POST /sync/push

请求（摘要，完整见 SYNC §4.1）：

```json
{
  "batch_id": "uuid",
  "device_id": "uuid",
  "cursor": 10410,
  "ops": [
    { "client_op_id": "uuid", "entity": "transaction", "entity_id": "uuid",
      "operation": "upsert", "base_version": 3, "restore_epoch": 0, "payload": { } }
  ]
}
```

响应 `200` 摘要：`{ "data": { "batch_id", "results": [...], "max_server_seq" } }`。响应中**不含** v1.0 已废弃的批次序号与推送提示字段（详见 SYNC_PROTOCOL §14）。

### 4.2 GET /sync/conflicts

```json
{ "data": [
    { "conflict_id": "uuid", "entity": "transaction", "entity_id": "uuid",
      "conflict_kind": "field", "status": "open",
      "base_version": 4, "server_version": 5,
      "local_payload": { }, "server_payload": { },
      "server_updated_at": "2026-12-08T03:20:55Z", "created_at": "2026-12-08T03:21:07Z" }
], "meta": { "page": 1, "page_size": 50, "total": 1, "has_next": false } }
```

### 4.3 POST /sync/conflicts/{conflict_id}/resolve

请求：

```json
{ "client_op_id": "uuid", "device_id": "uuid", "resolution": "client",
  "base_version": 5, "payload": { }, "note": "金额以手机端为准" }
```

响应 `200`：

```json
{ "data": {
    "conflict_id": "uuid",
    "status": "resolved_client",
    "resolution": "client",
    "entity": "transaction",
    "entity_id": "uuid",
    "authoritative_payload": { },
    "version": 6,
    "server_seq": 10425,
    "server_updated_at": "2026-12-08T04:02:11Z",
    "resolved_at": "2026-12-08T04:02:11Z",
    "idempotent_replay": false
} }
```

错误：`409 CONFLICT_STALE`（`base_version` 与当前 `server_version` 不符）、`409 IDEMPOTENCY_MISMATCH`、`404 NOT_FOUND`。

---

## 5. 健康与运维

| 端点 | 说明 |
| --- | --- |
| `GET /health` | `{ "status": "ok", "version": "1.0.0" }`（不查库） |
| `GET /health/ready` | 检查 DB 连通 |
| `GET /metrics` | P1，仅内网 |

## 6. 限流

| 端点组 | 限制 |
| --- | --- |
| `/auth/login`、`/auth/register` | 每 IP 10 次/分钟，每邮箱 5 次/5 分钟 |
| `/auth/refresh` | 每设备 30 次/分钟 |
| `/sync/push` | 每设备 100 次/分钟 |
| 其他 | 每用户 300 次/分钟 |

超限返回 `429` + `Retry-After`。

## 7. 契约测试要求（PHASE-14）

1. 每个端点至少 1 个正常用例 + 1 个错误用例。
2. 所有错误码必须出现在 §1.3 表格中。
3. 响应字段变更必须同步更新本文档与 OpenAPI 快照（`tests/contract/openapi_snapshot.json`），快照 diff 需人工确认。
4. **字段一致性机械检查**：`scripts/check_consistency.ps1` 校验 API 报文字段 ⊆ DATABASE 列名（含 `occurred_local_date`、`server_updated_at`、`fee_minor`、`currency_scale`）。
