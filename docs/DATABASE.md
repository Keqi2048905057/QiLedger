# Ledger 数据库设计（DATABASE）

| 项目 | 内容 |
| --- | --- |
| 版本 | v1.0（初稿，待 PHASE-03 冻结） |
| 数据库 | PostgreSQL 16（云端，待 ADR-001 确认）/ SQLite（客户端本地） |
| 策略 | 同一套逻辑模型，两份物理 DDL（Alembic / Drift） |
| 关联 | ER_DIAGRAM、ACCOUNTING_RULES、SYNC_PROTOCOL、ARCHITECTURE |

---

## 1. 通用设计约定

| 约定 | 取值 |
| --- | --- |
| 主键 | TEXT（UUIDv7 字符串，36 字符，客户端与 API 一致） |
| 用户域 | 业务表均有 user_id（服务端 uuid，客户端 TEXT），API 层强制注入 |
| 时间 | 服务端 TIMESTAMPTZ；客户端 INTEGER（UTC 毫秒） |
| 软删除 | deleted_at（NULL 表示未删除） |
| 乐观锁 | version INTEGER NOT NULL DEFAULT 1，每次写 +1 |
| 审计 | created_at、updated_at、origin_device_id |
| 金额 | BIGINT，字段后缀 _minor |
| 布尔 | 显式 is_ 前缀 |
| 枚举 | 存字符串，值集合在应用层约束 + DB CHECK |
| 命名 | 表名复数 snake_case；外键 xxx_id；索引 idx_table_cols；唯一 uq_table_cols |

### 1.1 软删除唯一约束（PostgreSQL）

```sql
CREATE UNIQUE INDEX uq_accounts_user_name
  ON accounts (user_id, name) WHERE deleted_at IS NULL;
```

### 1.2 软删除唯一约束（SQLite）

```sql
CREATE UNIQUE INDEX uq_accounts_user_name
  ON accounts (user_id, name) WHERE deleted_at IS NULL;  -- SQLite 同样支持部分索引
```

### 1.3 迁移策略

| 端 | 工具 | 规则 |
| --- | --- | --- |
| 服务端 | Alembic | 每个变更一个 revision；upgrade/downgrade 成对；禁止删除列（先弃用）；迁移必须可在空库与已有数据上执行 |
| 客户端 | Drift schemaVersion + MigrationStrategy | 每版 schemaVersion +1；提供 onUpgrade 迁移表；保留 schema_vN.json 快照用于迁移测试 |
| 导出文件 | schema_version 字段 | 导入时校验版本区间 |

## 2. 实体关系概览

```
users 1-N devices
users 1-N refresh_sessions
users 1-N accounts 1-N (transactions, transfers)
users 1-N categories（自关联 parent_id，深度 1）
users 1-N transactions N-1 accounts, N-1 categories
transactions 1-N transactions（refund 指向 original，通过 related_transaction_id）
users 1-N transfers N-1 accounts(from), N-1 accounts(to)
users 1-N budgets N-1 categories（可空）
users 1-N change_log（服务端变更日志）
users 1-N sync_conflicts
客户端额外：outbox、sync_state、conflicts、app_settings
```

## 3. 服务端表结构

### 3.1 users

| 字段 | 类型 | 约束 | 说明 |
| --- | --- | --- | --- |
| id | uuid | PK | |
| email | text | NOT NULL | 登录名，存储小写 |
| password_hash | text | NOT NULL | Argon2id |
| display_name | text | NOT NULL | 展示名 |
| locale | varchar(16) | DEFAULT 'zh-CN' | |
| time_zone | varchar(64) | DEFAULT 'Asia/Shanghai' | IANA 时区 |
| status | varchar(16) | DEFAULT 'active' | active / disabled |
| created_at / updated_at | timestamptz | NOT NULL | |
| deleted_at | timestamptz | NULL | |

索引：UNIQUE (email) WHERE deleted_at IS NULL

### 3.2 devices

| 字段 | 类型 | 约束 | 说明 |
| --- | --- | --- | --- |
| id | uuid | PK | 即 device_id |
| user_id | uuid | FK users NOT NULL | |
| name | text | NOT NULL | 设备名 |
| platform | varchar(16) | NOT NULL | android / windows |
| app_version | varchar(32) | | |
| last_seen_at | timestamptz | | |
| revoked_at | timestamptz | NULL | 踢出时间 |
| created_at / updated_at | timestamptz | | |

索引：(user_id, revoked_at)

### 3.3 refresh_sessions

| 字段 | 类型 | 约束 | 说明 |
| --- | --- | --- | --- |
| id | uuid | PK | session id（JWT sid 声明） |
| user_id | uuid | FK | |
| device_id | uuid | FK devices | |
| token_hash | text | NOT NULL UNIQUE | SHA-256(refresh_token)，不存明文 |
| issued_at / expires_at | timestamptz | NOT NULL | 默认 30 天 |
| revoked_at | timestamptz | NULL | |
| replaced_by | uuid | NULL | 旋转链 |
| user_agent | text | | |

### 3.4 accounts

| 字段 | 类型 | 约束 | 说明 |
| --- | --- | --- | --- |
| id | text | PK | UUIDv7 |
| user_id | uuid | FK users NOT NULL | |
| name | text | NOT NULL | |
| kind | varchar(32) | CHECK in (cash, debit_card, credit_card, e_wallet, investment, loan) | |
| currency | char(3) | DEFAULT 'CNY' | ISO 4217 |
| currency_scale | smallint | DEFAULT 2 | 最小单位小数位 |
| opening_balance_minor | bigint | DEFAULT 0 | |
| credit_limit_minor | bigint | NULL | 仅信用卡 |
| statement_day | smallint | NULL CHECK 1..28 | 账单日 |
| repayment_day | smallint | NULL CHECK 1..28 | 还款日 |
| icon / color / remark | text | | |
| sort_order | integer | DEFAULT 0 | |
| is_archived | boolean | DEFAULT false | |
| include_in_net_worth | boolean | DEFAULT true | |
| version | integer | DEFAULT 1 | |
| origin_device_id | uuid | | |
| created_at / updated_at | timestamptz | NOT NULL | |
| deleted_at | timestamptz | NULL | |

索引：UNIQUE (user_id, name) WHERE deleted_at IS NULL；(user_id, sort_order)

### 3.5 categories

| 字段 | 类型 | 约束 | 说明 |
| --- | --- | --- | --- |
| id | text | PK | |
| user_id | uuid | FK | |
| parent_id | text | FK categories NULL | 两级限制由应用层与 CHECK 共同保证 |
| name | text | NOT NULL | |
| kind | varchar(8) | CHECK in (income, expense) | |
| icon / color | text | | |
| sort_order | integer | DEFAULT 0 | |
| is_system | boolean | DEFAULT false | 系统预设不可删除 |
| is_hidden | boolean | DEFAULT false | |
| version | integer | DEFAULT 1 | |
| origin_device_id | uuid | | |
| created_at / updated_at | timestamptz | | |
| deleted_at | timestamptz | NULL | |

索引：UNIQUE (user_id, COALESCE(parent_id,''), name) WHERE deleted_at IS NULL（PG 需表达式索引；SQLite 用 IFNULL(parent_id,'')）
约束：CHECK (parent_id IS NULL OR parent_id <> id)

### 3.6 transactions

| 字段 | 类型 | 约束 | 说明 |
| --- | --- | --- | --- |
| id | text | PK | |
| user_id | uuid | FK | |
| kind | varchar(16) | CHECK in (expense, income, refund) | |
| amount_minor | bigint | CHECK > 0 | |
| account_id | text | FK accounts NOT NULL | 支出/收入/退款入账账户 |
| category_id | text | FK categories NULL | 退款可空（继承原交易） |
| category_name_snapshot | text | | 分类删除后的展示名 |
| occurred_at | timestamptz | NOT NULL | 发生时间 |
| note | text | | |
| payee | text | | P1 |
| refunded_minor | bigint | DEFAULT 0 | 派生缓存，可由退款记录重算 |
| related_transaction_id | text | FK transactions NULL | 退款指向原交易 |
| source_transfer_id | text | FK transfers NULL | 手续费交易指向转账 |
| currency | char(3) | DEFAULT 'CNY' | |
| version | integer | DEFAULT 1 | |
| origin_device_id | uuid | | |
| created_at / updated_at | timestamptz | | |
| deleted_at | timestamptz | NULL | |

索引：

```sql
CREATE INDEX idx_tx_user_occurred   ON transactions (user_id, occurred_at DESC)   WHERE deleted_at IS NULL;
CREATE INDEX idx_tx_account_occurred ON transactions (account_id, occurred_at DESC) WHERE deleted_at IS NULL;
CREATE INDEX idx_tx_category        ON transactions (user_id, category_id)        WHERE deleted_at IS NULL;
CREATE INDEX idx_tx_related         ON transactions (related_transaction_id)      WHERE related_transaction_id IS NOT NULL;
```

约束：CHECK (kind <> 'refund' OR related_transaction_id IS NOT NULL)

### 3.7 transfers

| 字段 | 类型 | 约束 | 说明 |
| --- | --- | --- | --- |
| id | text | PK | |
| user_id | uuid | FK | |
| from_account_id | text | FK accounts NOT NULL | |
| to_account_id | text | FK accounts NOT NULL | |
| amount_minor | bigint | CHECK > 0 | |
| fee_minor | bigint | DEFAULT 0 CHECK >= 0 | |
| fee_transaction_id | text | FK transactions NULL | 关联手续费支出 |
| occurred_at | timestamptz | NOT NULL | |
| note | text | | |
| currency | char(3) | DEFAULT 'CNY' | |
| version | integer | DEFAULT 1 | |
| origin_device_id | uuid | | |
| created_at / updated_at | timestamptz | | |
| deleted_at | timestamptz | NULL | |

约束：CHECK (from_account_id <> to_account_id)
索引：(user_id, occurred_at DESC) WHERE deleted_at IS NULL

### 3.8 budgets

| 字段 | 类型 | 约束 | 说明 |
| --- | --- | --- | --- |
| id | text | PK | |
| user_id | uuid | FK | |
| period | varchar(8) | CHECK in (monthly) | MVP 仅月度 |
| period_start | date | NOT NULL | 当月 1 日 |
| category_id | text | FK categories NULL | NULL 表示总预算 |
| amount_minor | bigint | CHECK > 0 | |
| version | integer | DEFAULT 1 | |
| origin_device_id | uuid | | |
| created_at / updated_at | timestamptz | | |
| deleted_at | timestamptz | NULL | |

索引：UNIQUE (user_id, period, period_start, COALESCE(category_id,'')) WHERE deleted_at IS NULL

### 3.9 change_log（服务端变更日志）

| 字段 | 类型 | 约束 | 说明 |
| --- | --- | --- | --- |
| seq | bigserial | PK | 全局单调游标 server_seq |
| user_id | uuid | FK NOT NULL | 拉取过滤 |
| entity | varchar(32) | NOT NULL | account / category / transaction / transfer / budget |
| entity_id | text | NOT NULL | |
| operation | varchar(16) | NOT NULL | upsert / delete |
| version | integer | NOT NULL | 变更后版本 |
| payload | jsonb | NOT NULL | 变更后完整快照 |
| device_id | uuid | NULL | 来源设备 |
| created_at | timestamptz | NOT NULL | |

索引：(user_id, seq)；(entity, entity_id)

### 3.10 sync_conflicts

| 字段 | 类型 | 说明 |
| --- | --- | --- |
| id | uuid | PK |
| user_id | uuid | FK |
| entity | varchar(32) | |
| entity_id | text | |
| client_op_id | uuid | NOT NULL |
| device_id | uuid | NOT NULL |
| base_version | integer | 客户端提交基线 |
| server_version | integer | 服务端当前版本 |
| local_payload | jsonb | 客户端提交内容 |
| server_payload | jsonb | 服务端当前内容 |
| resolution | varchar(16) | client / server / merged / manual |
| resolved_at | timestamptz | NULL |
| created_at | timestamptz | NOT NULL |

索引：(user_id, resolved_at)；GIN (local_payload jsonb_path_ops)

### 3.11 idempotency_keys（幂等表）

| 字段 | 类型 | 说明 |
| --- | --- | --- |
| user_id | uuid | PK 组成部分 |
| client_op_id | uuid | PK 组成部分 |
| response_status | smallint | 首次处理返回码 |
| response_body | jsonb | 首次处理响应体（用于重放） |
| created_at | timestamptz | 保留 30 天 |

主键：(user_id, client_op_id)

### 3.12 audit_logs

| 字段 | 类型 | 说明 |
| --- | --- | --- |
| id | bigserial | PK |
| user_id | uuid | |
| device_id | uuid | |
| action | varchar(64) | login / logout / register / sync_push / delete_account 等 |
| target | text | 资源标识（脱敏） |
| ip_hash | text | 哈希，不存明文 IP |
| result | varchar(16) | success / failure |
| meta | jsonb | 不含金额与备注原文 |
| created_at | timestamptz | |

## 4. 客户端本地表结构（SQLite / Drift）

与服务端逻辑一致，差异如下：

| 项 | 客户端 | 原因 |
| --- | --- | --- |
| 不建表 | users、devices、refresh_sessions、change_log、sync_conflicts、audit_logs、idempotency_keys | 服务端域 |
| 时间列 | INTEGER（UTC 毫秒） | SQLite 无原生时间类型 |
| uuid 列 | TEXT | |
| jsonb 列 | TEXT（JSON 字符串） | |
| 额外表 | outbox、sync_state、conflicts、app_settings | 同步与本地状态 |

### 4.1 outbox

| 字段 | 类型 | 说明 |
| --- | --- | --- |
| id | INTEGER PK AUTOINCREMENT | 本地顺序 |
| client_op_id | TEXT UNIQUE | UUID |
| entity | TEXT | |
| entity_id | TEXT | |
| operation | TEXT | upsert / delete |
| payload | TEXT | 变更后快照 JSON |
| base_version | INTEGER | 提交时版本 |
| device_id | TEXT | |
| created_at | INTEGER | |
| attempt_count | INTEGER | DEFAULT 0 |
| last_error | TEXT | |
| next_retry_at | INTEGER | 指数退避 |

索引：(next_retry_at, id)

### 4.2 sync_state（单行，id = 1）

| 字段 | 说明 |
| --- | --- |
| cursor | last_pulled_seq |
| device_id | 本机设备 ID |
| user_id | 当前登录用户（未登录为 NULL） |
| last_push_at / last_pull_at | 时间 |
| sync_status | idle / running / suspended / error |
| last_error | |

### 4.3 conflicts（本地）

| 字段 | 说明 |
| --- | --- |
| local_id | PK |
| server_conflict_id | 服务端冲突 id |
| entity / entity_id | |
| local_payload / server_payload | |
| status | open / resolved |
| resolution | |
| created_at / resolved_at | |

### 4.4 app_settings（单行）

主题模式、货币符号、小数位、周起始日、时区、语言、上次使用的账户/分类、同步开关。

## 5. 关键 SQL（服务端余额聚合）

```sql
WITH effects AS (
  SELECT account_id, amount_minor AS delta FROM transactions
    WHERE user_id = :uid AND kind = 'income' AND deleted_at IS NULL
  UNION ALL
  SELECT account_id, -amount_minor FROM transactions
    WHERE user_id = :uid AND kind = 'expense' AND deleted_at IS NULL
  UNION ALL
  SELECT account_id, amount_minor FROM transactions
    WHERE user_id = :uid AND kind = 'refund' AND deleted_at IS NULL
  UNION ALL
  SELECT from_account_id, -amount_minor FROM transfers
    WHERE user_id = :uid AND deleted_at IS NULL
  UNION ALL
  SELECT to_account_id, amount_minor FROM transfers
    WHERE user_id = :uid AND deleted_at IS NULL
)
SELECT a.id, a.opening_balance_minor + COALESCE(SUM(e.delta), 0) AS balance
FROM accounts a LEFT JOIN effects e ON e.account_id = a.id
WHERE a.user_id = :uid AND a.deleted_at IS NULL
GROUP BY a.id, a.opening_balance_minor;
```

## 6. 数据保留与清理

| 数据 | 保留策略 |
| --- | --- |
| 软删除记录 | 保留 180 天后由离线任务物理清理（建议） |
| change_log | 保留 90 天；客户端游标早于最小保留 seq 则强制全量 bootstrap |
| sync_conflicts | 保留 90 天 |
| idempotency_keys | 保留 30 天 |
| audit_logs | 保留 180 天 |
| refresh_sessions | 过期 7 天后清理 |

## 7. 待确认（PHASE-03 必须关闭）

- Q-01 PostgreSQL 是否确认（影响部分索引与 JSONB 表达）。
- Q-09 accounts 是否增加 balance_cache_minor（建议不加，余额保持派生）。
- 客户端是否单库单用户（建议：单库，user_id 过滤，退出登录保留本地数据）。
- categories 唯一索引的表达式写法需在 PHASE-09 用 SQLite 实际验证。