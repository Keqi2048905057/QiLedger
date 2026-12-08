# Ledger 实体关系图（ER_DIAGRAM）

> 与 `DATABASE.md` 一一对应。修改表结构必须先改本文件与 DATABASE.md，再改代码。

## 1. ER 图（Mermaid）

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
    DEVICES ||--o{ REFRESH_SESSIONS : issues
    DEVICES ||--o{ CHANGE_LOG : origin

    CATEGORIES ||--o{ CATEGORIES : "parent of"
    CATEGORIES ||--o{ TRANSACTIONS : classifies
    CATEGORIES ||--o{ BUDGETS : scopes

    ACCOUNTS ||--o{ TRANSACTIONS : "primary account"
    ACCOUNTS ||--o{ TRANSFERS : "from / to"

    TRANSACTIONS ||--o{ TRANSACTIONS : "refund -> original"
    TRANSFERS ||--o| TRANSACTIONS : "fee transaction"

    USERS {
        uuid id PK
        text email UK
        text password_hash
        text display_name
        varchar time_zone
        varchar status
        timestamptz created_at
        timestamptz deleted_at
    }
    DEVICES {
        uuid id PK
        uuid user_id FK
        text name
        varchar platform
        timestamptz last_seen_at
        timestamptz revoked_at
    }
    REFRESH_SESSIONS {
        uuid id PK
        uuid user_id FK
        uuid device_id FK
        text token_hash UK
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
        bigint opening_balance_minor
        bigint credit_limit_minor
        smallint statement_day
        boolean is_archived
        int version
        timestamptz deleted_at
    }
    CATEGORIES {
        text id PK
        uuid user_id FK
        text parent_id FK
        text name
        varchar kind
        boolean is_system
        boolean is_hidden
        int version
        timestamptz deleted_at
    }
    TRANSACTIONS {
        text id PK
        uuid user_id FK
        varchar kind
        bigint amount_minor
        text account_id FK
        text category_id FK
        timestamptz occurred_at
        bigint refunded_minor
        text related_transaction_id FK
        text source_transfer_id FK
        int version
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
        int version
        timestamptz deleted_at
    }
    BUDGETS {
        text id PK
        uuid user_id FK
        varchar period
        date period_start
        text category_id FK
        bigint amount_minor
        int version
        timestamptz deleted_at
    }
    CHANGE_LOG {
        bigserial seq PK
        uuid user_id FK
        varchar entity
        text entity_id
        varchar operation
        int version
        jsonb payload
        uuid device_id FK
    }
    SYNC_CONFLICTS {
        uuid id PK
        uuid user_id FK
        varchar entity
        text entity_id
        int base_version
        int server_version
        jsonb local_payload
        jsonb server_payload
        varchar resolution
    }
```

## 2. 客户端本地 ER（SQLite）

```mermaid
erDiagram
    SYNC_STATE ||--|| OUTBOX : "device context"
    ACCOUNTS ||--o{ TRANSACTIONS : "primary account"
    ACCOUNTS ||--o{ TRANSFERS : "from / to"
    CATEGORIES ||--o{ CATEGORIES : "parent of"
    CATEGORIES ||--o{ TRANSACTIONS : classifies
    CATEGORIES ||--o{ BUDGETS : scopes
    TRANSACTIONS ||--o{ TRANSACTIONS : "refund -> original"
    TRANSFERS ||--o| TRANSACTIONS : "fee transaction"
    OUTBOX }o--|| CONFLICTS : "failed op becomes"
    APP_SETTINGS
```

> 本地表结构同服务端业务表（accounts / categories / transactions / transfers / budgets），额外三张同步相关表（`outbox`、`sync_state`、`conflicts`）与 `app_settings`。

## 3. 基数说明

| 关系 | 基数 | 说明 |
| --- | --- | --- |
| users → accounts | 1:N | 单用户多账户 |
| users → transactions | 1:N | |
| categories → categories | 1:N（深度 1） | 两级：父与子 |
| transactions(expense) → transactions(refund) | 1:N | 一笔支出可多次退款 |
| transfers → transactions(fee) | 1:0..1 | 有手续费时生成 1 条支出 |
| accounts → transfers | 1:N（两端） | 通过 from/to 两字段，非独立关联表 |

## 4. 变更记录

| 版本 | 日期 | 变更 |
| --- | --- | --- |
| v1.0 | 2026-12-08 | 初始 ER 定义（PHASE-00） |