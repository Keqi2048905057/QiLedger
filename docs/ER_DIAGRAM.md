# Ledger 实体关系图（ER_DIAGRAM）

| 项目 | 内容 |
| --- | --- |
| 版本 | **v2.0（PHASE-00-R1 整改版）** |
| 对应 | `docs/DATABASE.md` v2.0（逐字段一致，B-30） |
| 规则 | 修改表结构必须先改本文件与 DATABASE.md，再改代码 |

> **v2.0 变化**：补齐 `server_updated_at`、`occurred_local_date`、`occurred_tz`、`occurred_offset_minutes`、`currency_scale`、`fee_minor`、`outbox.base_payload`/`restore_epoch`/`state`、`sync_conflicts.status`/`conflict_kind`/`sync_model`、`idempotency_keys.payload_hash` 等；修正客户端 ER 中 `SYNC_STATE ||--|| OUTBOX` 的错误基数（本来没有外键关系）。

## 1. 服务端 ER 图（PostgreSQL）

```mermaid
erDiagram
    USERS ||--o{ DEVICES : owns
    USERS ||--o{ REFRESH_SESSIONS : has
    USERS ||--o{ ACCOUNTS : owns
    USERS ||--o{ CATEGORIES : owns
    USERS ||--o{ TRANSACTIONS : owns
    USERS ||--o{ TRANSFERS : owns
    USERS ||--o{ BUDGETS : owns
    USERS ||--o{ CHANGE_LOG : emits
    USERS ||--o{ SYNC_CONFLICTS : has
    USERS ||--o{ IDEMPOTENCY_KEYS : has
    USERS ||--o{ AUDIT_LOGS : generates
    DEVICES ||--o{ REFRESH_SESSIONS : issues
    DEVICES ||--o{ CHANGE_LOG : origin

    CATEGORIES ||--o{ CATEGORIES : "parent of"
    CATEGORIES ||--o{ TRANSACTIONS : classifies
    CATEGORIES ||--o{ BUDGETS : scopes

    ACCOUNTS ||--o{ TRANSACTIONS : "primary account"
    ACCOUNTS ||--o{ TRANSFERS : "from"
    ACCOUNTS ||--o{ TRANSFERS : "to"

    TRANSACTIONS ||--o{ TRANSACTIONS : "refund -> original"
    TRANSFERS ||--o| TRANSACTIONS : "fee transaction"

    USERS {
        uuid id PK
        text email UK
        text password_hash
        text display_name
        varchar locale
        varchar time_zone "IANA，服务端时区真值源"
        varchar status
        timestamptz created_at
        timestamptz updated_at
        timestamptz server_updated_at
        timestamptz deleted_at
    }
    DEVICES {
        uuid id PK
        uuid user_id FK
        text name
        varchar platform
        varchar app_version
        timestamptz last_seen_at
        timestamptz revoked_at
    }
    REFRESH_SESSIONS {
        uuid id PK
        uuid user_id FK
        uuid device_id FK
        text token_hash UK
        timestamptz issued_at
        timestamptz expires_at
        timestamptz revoked_at
        uuid replaced_by
    }
    ACCOUNTS {
        text id PK
        uuid user_id FK
        text name
        varchar kind
        char currency
        smallint currency_scale
        bigint opening_balance_minor
        bigint credit_limit_minor
        smallint statement_day
        smallint repayment_day
        integer sort_order
        boolean is_archived
        boolean include_in_net_worth
        integer version
        timestamptz server_updated_at
        timestamptz deleted_at
    }
    CATEGORIES {
        text id PK
        uuid user_id FK
        text parent_id FK
        text name
        varchar kind
        integer sort_order
        boolean is_system
        boolean is_hidden
        integer version
        timestamptz server_updated_at
        timestamptz deleted_at
    }
    TRANSACTIONS {
        text id PK
        uuid user_id FK
        varchar kind
        bigint amount_minor
        text account_id FK
        text category_id FK
        text category_name_snapshot
        timestamptz occurred_at
        date occurred_local_date "本地日期锚点"
        varchar occurred_tz
        smallint occurred_offset_minutes
        text note
        bigint refunded_minor "派生缓存"
        text related_transaction_id FK
        text source_transfer_id FK
        char currency
        smallint currency_scale
        integer version
        timestamptz server_updated_at
        timestamptz deleted_at
    }
    TRANSFERS {
        text id PK
        uuid user_id FK
        text from_account_id FK
        text to_account_id FK
        bigint amount_minor
        bigint fee_minor
        text fee_transaction_id FK
        timestamptz occurred_at
        date occurred_local_date
        varchar occurred_tz
        smallint occurred_offset_minutes
        char currency
        smallint currency_scale
        integer version
        timestamptz server_updated_at
        timestamptz deleted_at
    }
    BUDGETS {
        text id PK
        uuid user_id FK
        varchar period
        date period_start
        text category_id FK
        bigint amount_minor
        char currency
        smallint currency_scale
        integer version
        timestamptz server_updated_at
        timestamptz deleted_at
    }
    CHANGE_LOG {
        bigserial seq PK
        uuid user_id FK
        varchar entity
        text entity_id
        varchar operation
        integer version
        jsonb payload
        uuid device_id FK
        timestamptz created_at
    }
    SYNC_CONFLICTS {
        uuid id PK
        uuid user_id FK
        varchar entity
        text entity_id
        uuid client_op_id
        uuid device_id FK
        integer base_version
        integer server_version
        jsonb local_payload
        jsonb server_payload
        varchar conflict_kind
        varchar status
        varchar sync_model
        varchar resolution
        uuid resolve_op_id
        uuid resolved_by_device_id
        timestamptz created_at
        timestamptz resolved_at
    }
    IDEMPOTENCY_KEYS {
        uuid user_id PK
        uuid client_op_id PK
        varchar scope
        uuid batch_id
        char payload_hash
        smallint response_status
        jsonb response_body
        timestamptz created_at
    }
    AUDIT_LOGS {
        bigserial id PK
        uuid user_id
        uuid device_id
        varchar action
        text target
        text ip_hash
        varchar result
        jsonb meta
        timestamptz created_at
    }
```

## 2. 客户端本地 ER（SQLite / Drift）

```mermaid
erDiagram
    ACCOUNTS ||--o{ TRANSACTIONS : "primary account"
    ACCOUNTS ||--o{ TRANSFERS : "from"
    ACCOUNTS ||--o{ TRANSFERS : "to"
    CATEGORIES ||--o{ CATEGORIES : "parent of"
    CATEGORIES ||--o{ TRANSACTIONS : classifies
    CATEGORIES ||--o{ BUDGETS : scopes
    TRANSACTIONS ||--o{ TRANSACTIONS : "refund -> original"
    TRANSFERS ||--o| TRANSACTIONS : "fee transaction"

    ACCOUNTS {
        text id PK
        text user_id "匿名=local_user_uuid"
        text name
        text kind
        text currency
        integer currency_scale
        integer opening_balance_minor
        integer credit_limit_minor
        integer version "服务端版本镜像"
        integer sync_base_version
        integer local_revision
        integer server_updated_at
        integer deleted_at
    }
    CATEGORIES {
        text id PK
        text user_id
        text parent_id FK
        text parent_key "IFNULL(parent_id,'')"
        text name
        text kind
        integer version
        integer sync_base_version
        integer local_revision
        integer server_updated_at
        integer deleted_at
    }
    TRANSACTIONS {
        text id PK
        text user_id
        text kind
        integer amount_minor
        text account_id FK
        text category_id FK
        integer occurred_at "UTC ms"
        text occurred_local_date "YYYY-MM-DD"
        text occurred_tz
        integer occurred_offset_minutes
        integer refunded_minor "派生缓存"
        text related_transaction_id FK
        text source_transfer_id
        integer version
        integer sync_base_version
        integer local_revision
        integer server_updated_at
        integer deleted_at
    }
    TRANSFERS {
        text id PK
        text user_id
        text from_account_id FK
        text to_account_id FK
        integer amount_minor
        integer fee_minor
        text fee_transaction_id FK
        integer occurred_at
        text occurred_local_date
        text occurred_tz
        integer occurred_offset_minutes
        integer version
        integer sync_base_version
        integer local_revision
        integer server_updated_at
        integer deleted_at
    }
    BUDGETS {
        text id PK
        text user_id
        text period
        text period_start
        text category_id FK
        text category_key
        integer amount_minor
        integer version
        integer sync_base_version
        integer local_revision
        integer server_updated_at
        integer deleted_at
    }
    OUTBOX {
        integer id PK
        text client_op_id UK
        text user_id
        text entity
        text entity_id
        text operation
        text payload "变更后快照"
        text base_payload "变更前基线"
        integer base_version
        integer restore_epoch
        text device_id
        text state
        integer attempt_count
        text last_error_code
        integer next_retry_at
        integer created_at
    }
    SYNC_STATE {
        integer id PK "恒为 1"
        integer cursor "change_log.seq 水位"
        text device_id
        text user_id
        text local_user_uuid
        text phase
        integer last_success_at
        integer pending_count
        integer error_count
        integer conflict_count
        text runner_lock_owner
    }
    CONFLICTS {
        text conflict_id PK
        text entity
        text entity_id
        text status
        text conflict_kind
        integer base_version
        integer server_version
        text local_payload
        text server_payload
        integer server_updated_at
        integer created_at
        integer resolved_at
    }
    APP_SETTINGS {
        integer id PK "恒为 1"
        text theme_mode
        text locale
        text currency_symbol
        integer currency_scale
        integer week_start
        text time_zone
        text time_zone_override
        integer sync_enabled
        text api_base_url
        integer schema_version
    }
```

> **说明**：`outbox`、`sync_state`、`conflicts`、`app_settings` 是**独立的本地状态表**，与业务表之间**没有数据库外键**（outbox 通过 `(entity, entity_id)` 逻辑关联）；`sync_state` 与 `outbox` 之间是"同一设备上下文"的逻辑关系，不是外键关系（v1.0 误标为 `||--||`，已修正）。

## 3. 基数说明

| 关系 | 基数 | 说明 |
| --- | --- | --- |
| users → accounts | 1:N | 单用户多账户 |
| users → transactions | 1:N | |
| categories → categories | 1:N（深度 1） | 两级：父与子 |
| transactions(expense) → transactions(refund) | 1:N | 一笔支出可多次退款 |
| transfers → transactions(fee) | 1:0..1 | `fee_minor > 0` 时生成 1 条支出交易（`uq_transfers_fee_tx` 保证唯一） |
| transactions(fee) → transfers | N:0..1 | `source_transfer_id` 反向引用（循环外键，见 DATABASE §3.7） |
| accounts → transfers | 1:N（两端） | 通过 `from_account_id` / `to_account_id` 两字段，非独立关联表 |
| users → sync_conflicts | 1:N | 同一 `(entity, entity_id)` 最多 1 条 `status='open'` |

## 4. 字段级一致性核对清单（PHASE-03/09/13 对照实现）

| # | 核对项 | DATABASE v2.0 依据 | ER 图依据 |
| --- | --- | --- | --- |
| 1 | 所有业务表有 `server_updated_at` | §3.4~§3.8 | 各实体块 |
| 2 | `transactions`/`transfers` 有四个时间锚点字段 | §3.6 / §3.7 | 同 |
| 3 | 金额列全部 `*_minor` | §1 | 同 |
| 4 | 货币列全部 `currency` + `currency_scale` | §3.4~§3.8 | 同 |
| 5 | 手续费统一 `fee_minor` | §3.7 | TRANSFERS |
| 6 | 客户端有 `local_revision` / `sync_base_version` | §4.0 | 各实体块 |
| 7 | `outbox` 有 `base_payload` / `restore_epoch` / `state` | §4.6 | OUTBOX |
| 8 | `change_log.seq` 是唯一游标来源 | §3.9 | CHANGE_LOG |
| 9 | `sync_conflicts` 有 `status` / `conflict_kind` / `sync_model` | §3.10 | SYNC_CONFLICTS |
| 10 | `idempotency_keys` 有 `payload_hash` / `scope` / `batch_id` | §3.11 | IDEMPOTENCY_KEYS |

## 5. 变更记录

| 版本 | 日期 | 变更 |
| --- | --- | --- |
| v1.0 | 2026-12-08 | 初始 ER 定义（PHASE-00） |
| v2.0 | 2026-12-08 | PHASE-00-R1 整改：逐字段对齐 DATABASE v2.0；补齐时间锚点/币种量纲/`server_updated_at`/冲突状态/同步基线字段；修正客户端 `SYNC_STATE||--||OUTBOX` 的错误基数（B-30） |
