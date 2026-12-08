# Ledger API 规范（API_SPEC）

| 项目 | 内容 |
| --- | --- |
| 版本 | v1.0（初稿，待 PHASE-04 冻结） |
| Base URL | `https://<host>/api/v1` |
| 格式 | JSON（UTF-8），时间统一 ISO-8601 UTC（`2026-12-08T03:21:00Z`） |
| 认证 | `Authorization: Bearer <access_token>` |
| 契约机器可读 | FastAPI 自动生成 OpenAPI 3.1（`/api/v1/openapi.json`），作为 Apifox 导入源 |
| 关联 | ARCHITECTURE、DATABASE、SYNC_PROTOCOL |

---

## 1. 通用约定

### 1.1 请求头

| 头 | 必需 | 说明 |
| --- | --- | --- |
| `Authorization` | 除公开端点 | `Bearer <jwt>` |
| `X-Device-Id` | 是（登录后所有请求） | 设备标识（UUID），服务端校验归属 |
| `X-Request-Id` | 建议 | 客户端生成 UUID，用于链路追踪 |
| `Idempotency-Key` | 单个写接口可选 | 等价于 `client_op_id` |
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

| HTTP | 错误码 | 含义 |
| --- | --- | --- |
| 400 | `VALIDATION_ERROR` | 请求体字段非法 |
| 400 | `AMOUNT_INVALID` / `AMOUNT_OUT_OF_RANGE` | 金额非法 |
| 400 | `TRANSFER_SAME_ACCOUNT` / `CURRENCY_MISMATCH` | 转账非法 |
| 400 | `REFUND_EXCEEDS_ORIGINAL` | 退款超额 |
| 400 | `CATEGORY_DEPTH_EXCEEDED` | 分类超过两级 |
| 401 | `UNAUTHORIZED` / `TOKEN_EXPIRED` / `TOKEN_INVALID` | 认证失败 |
| 403 | `FORBIDDEN` / `DEVICE_REVOKED` | 无权限/设备被踢 |
| 404 | `NOT_FOUND` | 资源不存在（含跨用户访问，统一 404 防探测） |
| 409 | `VERSION_CONFLICT` | 版本冲突 |
| 409 | `UNIQUE_CONFLICT` | 名称重复 |
| 409 | `TRANSACTION_HAS_REFUNDS` | 存在退款不可删 |
| 409 | `ENTITY_IN_USE` | 被引用不可删 |
| 422 | `DEPENDENCY_FAILED` | 依赖资源缺失（如账户已删除） |
| 429 | `RATE_LIMITED` | 限流 |
| 500 | `INTERNAL_ERROR` | 服务端异常（不含堆栈） |
| 503 | `SERVICE_UNAVAILABLE` | 维护/依赖不可用 |

### 1.4 分页规范

| 参数 | 默认 | 范围 | 说明 |
| --- | --- | --- | --- |
| `page` | 1 | ≥1 | 页码（列表型 API） |
| `page_size` | 50 | 1–200 | |
| `cursor` | — | — | 仅同步 pull 使用（见 SYNC_PROTOCOL） |
| `sort` | `occurred_at:desc` | 白名单字段 | |

### 1.5 时间与金额

- 请求/响应时间：ISO-8601 UTC 字符串。
- 金额：整数（最小单位），字段名 `*_minor`。**不得**使用字符串小数。
- 查询时间范围：`occurred_from`（含）、`occurred_to`（不含）。

### 1.6 幂等

所有 `POST/PATCH/DELETE` 业务写接口支持 `Idempotency-Key`（或请求体 `client_op_id`），同 key 重复请求返回首次结果（`200` 带上原始响应，新增 `meta.idempotent_replay: true`）。

---

## 2. 认证 API

### 2.1 POST /auth/register

请求：

```json
{ "email": "user@example.com", "password": "P@ssw0rd1", "display_name": "小明", "device": { "name": "Xiaomi 14", "platform": "android" } }
```

响应 `201`：

```json
{ "data": {
    "user": { "id": "uuid", "email": "user@example.com", "display_name": "小明", "time_zone": "Asia/Shanghai" },
    "device": { "id": "uuid" },
    "access_token": "jwt", "token_type": "Bearer", "expires_in": 900,
    "refresh_token": "opaque-string"
} }
```

错误：`EMAIL_EXISTS(409)`、`VALIDATION_ERROR(400)`（密码强度不足）。

### 2.2 POST /auth/login

请求：`{ "email": "...", "password": "...", "device": { "id": "可选，已注册设备", "name": "...", "platform": "windows" } }`

响应 `200`：同 register。错误：`INVALID_CREDENTIALS(401)`（不区分用户不存在/密码错误）、`ACCOUNT_DISABLED(403)`、`RATE_LIMITED(429)`。

### 2.3 POST /auth/refresh

请求：`{ "refresh_token": "...", "device_id": "uuid" }`

响应 `200`：新的 `access_token` + **旋转后的** `refresh_token`（旧 token 立即失效；检测到重放 → 撤销整条链并返回 `TOKEN_REUSE_DETECTED(401)`）。

### 2.4 POST /auth/logout

请求：`{ "refresh_token": "..." }` → `204`。

### 2.5 GET /users/me → `{ id, email, display_name, time_zone, locale, created_at }`

### 2.6 PATCH /users/me → 更新 `display_name` / `time_zone` / `locale` / `password`（需 `current_password`）

### 2.7 GET /devices → 设备列表（id/name/platform/app_version/last_seen_at/当前设备标记）

### 2.8 DELETE /devices/{device_id} → 撤销该设备全部会话（`204`）

---

## 3. 业务 API（资源 CRUD 模式）

所有业务资源遵循统一模式：

| 方法 | 路径 | 说明 |
| --- | --- | --- |
| GET | `/{resource}` | 列表（分页、筛选、`include_deleted=false` 默认） |
| GET | `/{resource}/{id}` | 详情 |
| POST | `/{resource}` | 创建（携带 `client_op_id`） |
| PATCH | `/{resource}/{id}` | 更新（必须携带 `base_version`） |
| DELETE | `/{resource}/{id}` | 软删除（携带 `base_version`） |
| POST | `/{resource}/{id}/restore` | 从回收站恢复 |

### 3.1 /accounts

`POST` 请求体：

```json
{
  "client_op_id": "uuid",
  "name": "招商银行",
  "kind": "debit_card",
  "currency": "CNY",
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

响应 `201`：`{ "data": { ...account, "version": 1, "created_at": "...", "updated_at": "..." } }`

列表筛选：`include_archived=true|false`（默认 false）、`kind=credit_card`。

`GET /accounts/{id}/summary` → `{ balance_minor, month_income_minor, month_expense_minor, owed_minor, available_credit_minor }`

### 3.2 /categories

`POST`：

```json
{ "client_op_id": "uuid", "name": "餐饮", "kind": "expense", "parent_id": null, "icon": "restaurant", "color": "#FF7043", "sort_order": 1 }
```

约束：`parent_id` 指向的父分类必须同 `kind`、且父自身 `parent_id = null`（否则 `CATEGORY_DEPTH_EXCEEDED`）。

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
  "note": "早餐",
  "currency": "CNY"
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
  "note": "退货"
}
```

`GET /transactions?occurred_from=&occurred_to=&account_id=&category_id=&kind=&q=&include_deleted=false&page=1&page_size=50`

`GET /transactions/{id}` 返回含 `refunded_minor`、`refunds: [{id, amount_minor, occurred_at}]`。

`DELETE /transactions/{id}` 若存在未删除退款 → `409 TRANSACTION_HAS_REFUNDS`。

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
  "note": "工资转入支付宝"
}
```

`GET /transfers` 同列表规范。

### 3.5 /budgets

`POST`：`{ "client_op_id", "period": "monthly", "period_start": "2026-12-01", "category_id": null, "amount_minor": 300000 }`

`GET /budgets/status?period_start=2026-12-01` → 返回每个预算的 `spent_minor`、`remaining_minor`、`percent`（服务端仅做汇总查询，规则见 ACCOUNTING_RULES §7）。

### 3.6 /stats

| 端点 | 说明 |
| --- | --- |
| `GET /stats/summary?from=&to=&tz=` | 收入、支出、结余、净资产 |
| `GET /stats/by-category?from=&to=&kind=expense` | 分类聚合 |
| `GET /stats/trend?from=&to=&granularity=day\|week\|month` | 时间序列 |
| `GET /stats/by-account?from=&to=` | 账户维度 |

> 统计端点用于**多端一致校验**（PHASE-17），客户端 UI 仍以本地计算为主。

### 3.7 /export · /import

| 端点 | 说明 |
| --- | --- |
| `GET /export/json?include=all` | 返回全量 JSON（含 `schema_version`），用于备份下载 |
| `GET /export/csv?kind=expense` | 返回 CSV（UTF-8 BOM） |
| `POST /import/json` | 上传导入，返回 `{ imported, skipped, errors[] }`，单事务 |

---

## 4. 同步 API（详见 SYNC_PROTOCOL）

| 方法 | 路径 | 说明 |
| --- | --- | --- |
| POST | `/sync/push` | 批量提交本地变更（幂等） |
| GET | `/sync/pull?cursor=&limit=200` | 增量拉取变更 |
| GET | `/sync/bootstrap?page_size=500` | 全量快照分页（首次同步） |
| GET | `/sync/conflicts` | 未解决冲突列表 |
| POST | `/sync/conflicts/{id}/resolve` | 提交解决方案 |

`POST /sync/push` 请求：

```json
{
  "device_id": "uuid",
  "client_seq": 128,
  "ops": [
    { "client_op_id": "uuid", "entity": "transaction", "entity_id": "uuid",
      "operation": "upsert", "base_version": 3, "payload": { ... } }
  ]
}
```

响应 `200`：

```json
{
  "data": {
    "results": [ { "client_op_id": "uuid", "status": "applied", "version": 4, "server_seq": 1042 } ],
    "conflicts": [ { "client_op_id": "uuid", "entity": "transaction", "entity_id": "uuid",
                     "server_version": 5, "conflict_id": "uuid", "server_payload": { ... } } ],
    "next_push_hint": 0
  }
}
```

---

## 5. 健康与运维

| 端点 | 说明 |
| --- | --- |
| `GET /health` | `{ "status": "ok", "version": "1.0.0" }`（不查库） |
| `GET /health/ready` | 检查 DB 连通（部署健康检查用） |
| `GET /metrics` | P1，仅内网 |

## 6. 限流

| 端点组 | 限制 |
| --- | --- |
| `/auth/login`、`/auth/register` | 每 IP 10 次/分钟，每邮箱 5 次/5 分钟 |
| `/auth/refresh` | 每设备 30 次/分钟 |
| 其他 | 每用户 300 次/分钟 |

超限返回 `429` + `Retry-After`。

## 7. 契约测试要求（PHASE-14）

1. 每个端点至少 1 个正常用例 + 1 个错误用例。
2. 所有错误码必须出现在本文档表格中。
3. 响应字段变更必须同步更新本文档与 OpenAPI 快照（`tests/contract/openapi_snapshot.json`），快照 diff 需人工确认。