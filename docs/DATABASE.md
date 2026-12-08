# Ledger 数据库设计（DATABASE）

| 项目 | 内容 |
| --- | --- |
| 版本 | **v2.0（PHASE-00-R1 整改版）** |
| 数据库 | **PostgreSQL 16**（云端，`[已确认]` 依 DECISION-LOG D-01）/ SQLite（客户端本地） |
| 策略 | 同一套逻辑模型，两份物理 DDL（Alembic / Drift） |
| 关联 | ER_DIAGRAM、ACCOUNTING_RULES、SYNC_PROTOCOL v2.0、ARCHITECTURE |
| 整改依据 | 审查 B-05~B-10、B-13、B-15、B-19、B-20、B-21、B-22、B-29、B-30、B-31、D-01、D-05、D-06、D-09 |

> **v2.0 实质变化**
>
> | 变化 | 审查 ID |
> | --- | --- |
> | 服务端业务表新增 `server_updated_at`（服务端生成，LWW 唯一基准） | B-13 |
> | 客户端业务表引入 `local_revision` / `sync_base_version` / `server_updated_at` 三列，本地编辑不再动 `version` | B-03 / B-04 |
> | `outbox` 增加 `base_payload`、`restore_epoch`、`state`、`user_id` | B-09 / B-10 / B-16 |
> | `sync_conflicts` 增加 `sync_model`、`status`、`resolve_op_id`、`resolved_by_device_id` | B-11 / B-18 |
> | 全部客户端表给出字段级 DDL（含索引、约束、检查） | B-22 |
> | 时间双锚点：`*_at`(UTC) + `*_local_date` + `*_tz` + `*_offset_minutes` | B-05 / D-05 |
> | 币种量纲统一：全部金额列统一 `_minor` + `currency` + `currency_scale` | B-币种 / D |
> | 手续费字段统一 `fee_minor`，并约束 `fee_transaction_id.amount_minor == fee_minor` | B-手续费 / C |
> | Windows 数据库路径改 `%LOCALAPPDATA%`；WAL 安全备份；单实例写入 | B-Windows |
> | 表名与 ER 图逐字段对齐 | B-30 |

---

## 1. 通用设计约定

| 约定 | 服务端（PostgreSQL） | 客户端（SQLite/Drift） |
| --- | --- | --- |
| 主键 | `text`（UUIDv7 字符串，36 字符） | `TEXT`，同值 |
| 用户域 | `user_id uuid NOT NULL` | `user_id TEXT NOT NULL`（匿名期 = `local_user_uuid`，见 SYNC §8.1） |
| 时间（绝对） | `timestamptz` | `INTEGER`（UTC 毫秒） |
| 本地日期锚点 | `date` | `TEXT`（`YYYY-MM-DD`） |
| 时区标识 | `varchar(64)`（IANA） | `TEXT`（IANA） |
| 软删除 | `deleted_at`（NULL 表示未删除） | 同 |
| 服务端版本 | `version integer NOT NULL DEFAULT 1`（**仅服务端写**） | `version INTEGER NOT NULL DEFAULT 0`（只读镜像） |
| 本地版本 | — | `local_revision INTEGER NOT NULL DEFAULT 1` |
| 同步基线 | — | `sync_base_version INTEGER NOT NULL DEFAULT 0` |
| 仲裁时间 | `server_updated_at timestamptz NOT NULL DEFAULT now()`（**服务器生成**） | `server_updated_at INTEGER NOT NULL DEFAULT 0` |
| 审计 | `created_at`、`updated_at`、`origin_device_id` | `created_at`、`updated_at`、`origin_device_id` |
| 金额 | `bigint`，后缀 `_minor` | `INTEGER`（64 位），同后缀 |
| 币种 | `char(3)` + `currency_scale smallint` | 同 |
| 布尔 | `is_` / `has_` 前缀 | 同 |
| 枚举 | `varchar` + `CHECK` 值集合 | `TEXT` + `CHECK` |
| 命名 | 表名复数 snake_case；`idx_*` / `uq_*` / `ck_*` / `fk_*` | 同 |

### 1.1 软删除唯一约束（PostgreSQL）

```sql
CREATE UNIQUE INDEX uq_accounts_user_name
  ON accounts (user_id, name) WHERE deleted_at IS NULL;
```

### 1.2 软删除唯一约束（SQLite）

```sql
CREATE UNIQUE INDEX uq_accounts_user_name
  ON accounts (user_id, name) WHERE deleted_at IS NULL;   -- SQLite 3.x 支持部分索引
```

> **PHASE-09 必须实测**：`COALESCE(parent_id,'')` 表达式索引在 SQLite 的可用性。若不可用，退化为"生成列 `parent_key`（`IFNULL(parent_id,'')`）+ 复合唯一索引"，并在 Drift 表定义中显式声明。

### 1.3 迁移策略

| 端 | 工具 | 目录 | 规则 |
| --- | --- | --- | --- |
| 服务端 | Alembic | **`backend/alembic/`**（唯一迁移目录，禁止 `backend/migrations/`） | 每个变更一个 revision；`upgrade`/`downgrade` 成对；禁止 `DROP COLUMN`（先弃用）；必须可在空库与已有数据上执行 |
| 客户端 | Drift `schemaVersion` + `MigrationStrategy` | `client/packages/ledger_data/lib/src/db/migration/` | 每版 `schemaVersion+1`；提供 `onUpgrade`；保留 `schema_vN.json` 快照供迁移测试 |
| 导出文件 | `schema_version` 字段 | — | 导入时校验版本区间 |

> **统一说明**：`backend/migrations/` 目录（原 `.gitkeep` 占位）为 **v1.0 遗留误命名**，已删除。服务端迁移目录**唯一**为 `backend/alembic/`。

## 2. 实体关系概览

```
users 1-N devices
users 1-N refresh_sessions
users 1-N accounts            accounts 1-N transactions
users 1-N categories (自关联 parent_id，深度 1)
transactions N-1 accounts / N-1 categories
transactions 1-N transactions (refund -> original，via related_transaction_id)
users 1-N transfers           N-1 accounts(from) / N-1 accounts(to)
transfers 1:0..1 transactions (via fee_transaction_id)
users 1-N budgets             N-1 categories(可空)
users 1-N change_log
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
| password_algo | varchar(32) | DEFAULT 'argon2id' | 便于算法升级 |
| display_name | text | NOT NULL | 展示名 |
| locale | varchar(16) | DEFAULT 'zh-CN' | |
| time_zone | varchar(64) | NOT NULL, DEFAULT 'Asia/Shanghai' | **IANA 时区，服务端统一时区真值源**（D-05 / B-05） |
| status | varchar(16) | DEFAULT 'active' CHECK in (active, disabled) | |
| created_at / updated_at | timestamptz | NOT NULL | |
| server_updated_at | timestamptz | NOT NULL DEFAULT now() | |
| deleted_at | timestamptz | NULL | |

索引：`UNIQUE (email) WHERE deleted_at IS NULL`。

> **`users.time_zone` 是"用户账务时区"的唯一真值源**。客户端设置页修改时区 → `PATCH /users/me` → 服务端更新；离线时客户端只改本地 `app_settings.time_zone_override` 并在联网后提交。统计、预算、月边界的**权威口径**一律使用该值；客户端本地计算用 `app_settings.time_zone`（联网时与服务端一致）。

### 3.2 devices

| 字段 | 类型 | 约束 | 说明 |
| --- | --- | --- | --- |
| id | uuid | PK | 即 device_id |
| user_id | uuid | FK users NOT NULL | |
| name | text | NOT NULL | 设备名 |
| platform | varchar(16) | NOT NULL CHECK in (android, windows) | |
| app_version | varchar(32) | | |
| last_seen_at | timestamptz | | |
| revoked_at | timestamptz | NULL | 踢出时间 |
| created_at / updated_at | timestamptz | NOT NULL | |

索引：`idx_devices_user (user_id, revoked_at)`。

### 3.3 refresh_sessions

| 字段 | 类型 | 约束 | 说明 |
| --- | --- | --- | --- |
| id | uuid | PK | session id（JWT `sid` 声明） |
| user_id | uuid | FK NOT NULL | |
| device_id | uuid | FK devices NOT NULL | |
| token_hash | text | NOT NULL UNIQUE | SHA-256(refresh_token)，不存明文 |
| issued_at / expires_at | timestamptz | NOT NULL | 默认 30 天 |
| revoked_at | timestamptz | NULL | |
| replaced_by | uuid | NULL | 旋转链 |
| user_agent | text | | |

索引：`idx_sessions_user (user_id, revoked_at)`、`idx_sessions_device (device_id)`。

### 3.4 accounts

| 字段 | 类型 | 约束 | 说明 |
| --- | --- | --- | --- |
| id | text | PK | UUIDv7 |
| user_id | uuid | FK NOT NULL | |
| name | text | NOT NULL | |
| kind | varchar(32) | NOT NULL CHECK in (cash, debit_card, credit_card, e_wallet, investment, loan) | |
| currency | char(3) | NOT NULL DEFAULT 'CNY' | ISO 4217（MVP 仅 CNY） |
| currency_scale | smallint | NOT NULL DEFAULT 2 CHECK BETWEEN 0 AND 4 | 最小单位小数位 |
| opening_balance_minor | bigint | NOT NULL DEFAULT 0 | |
| credit_limit_minor | bigint | NULL CHECK >= 0 | 仅信用卡 |
| statement_day | smallint | NULL CHECK BETWEEN 1 AND 28 | 账单日 |
| repayment_day | smallint | NULL CHECK BETWEEN 1 AND 28 | 还款日 |
| icon / color / remark | text | | |
| sort_order | integer | NOT NULL DEFAULT 0 | |
| is_archived | boolean | NOT NULL DEFAULT false | |
| include_in_net_worth | boolean | NOT NULL DEFAULT true | |
| version | integer | NOT NULL DEFAULT 1 | |
| origin_device_id | uuid | | |
| created_at / updated_at | timestamptz | NOT NULL | |
| server_updated_at | timestamptz | NOT NULL DEFAULT now() | |
| deleted_at | timestamptz | NULL | |

索引：`uq_accounts_user_name UNIQUE (user_id, name) WHERE deleted_at IS NULL`、`idx_accounts_sort (user_id, sort_order)`。
约束：`ck_accounts_credit CHECK (kind='credit_card' OR (credit_limit_minor IS NULL AND statement_day IS NULL AND repayment_day IS NULL))`。

### 3.5 categories

| 字段 | 类型 | 约束 | 说明 |
| --- | --- | --- | --- |
| id | text | PK | |
| user_id | uuid | FK NOT NULL | |
| parent_id | text | FK categories NULL | 两级限制 |
| name | text | NOT NULL | |
| kind | varchar(8) | NOT NULL CHECK in (income, expense) | |
| icon / color | text | | |
| sort_order | integer | NOT NULL DEFAULT 0 | |
| is_system | boolean | NOT NULL DEFAULT false | 系统预设不可删除 |
| is_hidden | boolean | NOT NULL DEFAULT false | |
| version | integer | NOT NULL DEFAULT 1 | |
| origin_device_id | uuid | | |
| created_at / updated_at | timestamptz | NOT NULL | |
| server_updated_at | timestamptz | NOT NULL DEFAULT now() | |
| deleted_at | timestamptz | NULL | |

索引：`uq_categories_scope UNIQUE (user_id, COALESCE(parent_id,''), name) WHERE deleted_at IS NULL`、`idx_categories_parent (user_id, parent_id, sort_order)`。
约束：`ck_categories_no_self CHECK (parent_id IS NULL OR parent_id <> id)`。

### 3.6 transactions

| 字段 | 类型 | 约束 | 说明 |
| --- | --- | --- | --- |
| id | text | PK | |
| user_id | uuid | FK NOT NULL | |
| kind | varchar(16) | NOT NULL CHECK in (expense, income, refund) | |
| amount_minor | bigint | NOT NULL CHECK > 0 | |
| account_id | text | FK accounts NOT NULL | 支出/收入/退款入账账户 |
| category_id | text | FK categories NULL | 退款可空（继承原交易） |
| category_name_snapshot | text | | 分类删除后的展示名 |
| occurred_at | timestamptz | NOT NULL | 绝对时间（UTC） |
| occurred_local_date | date | NOT NULL | **本地账务日期锚点**（D-05） |
| occurred_tz | varchar(64) | NOT NULL | 记账时 IANA 时区 |
| occurred_offset_minutes | smallint | NOT NULL CHECK BETWEEN -840 AND 840 | 记账时 UTC 偏移（分钟） |
| note | text | | |
| payee | text | | P1 |
| refunded_minor | bigint | NOT NULL DEFAULT 0 | **派生缓存**，禁止客户端提交/合并 |
| related_transaction_id | text | FK transactions NULL | 退款指向原交易 |
| **source_transfer_id** | text | **FK transfers NULL**（循环外键，见 §3.7 说明） | 手续费交易指向转账 |
| currency | char(3) | NOT NULL DEFAULT 'CNY' | |
| currency_scale | smallint | NOT NULL DEFAULT 2 | |
| version | integer | NOT NULL DEFAULT 1 | |
| origin_device_id | uuid | | |
| created_at / updated_at | timestamptz | NOT NULL | |
| server_updated_at | timestamptz | NOT NULL DEFAULT now() | |
| deleted_at | timestamptz | NULL | |

索引：

```sql
CREATE INDEX idx_tx_user_date   ON transactions (user_id, occurred_local_date DESC, occurred_at DESC) WHERE deleted_at IS NULL;
CREATE INDEX idx_tx_account_date ON transactions (account_id, occurred_local_date DESC) WHERE deleted_at IS NULL;
CREATE INDEX idx_tx_category    ON transactions (user_id, category_id) WHERE deleted_at IS NULL;
CREATE INDEX idx_tx_related     ON transactions (related_transaction_id) WHERE related_transaction_id IS NOT NULL;
CREATE INDEX idx_tx_source_tx   ON transactions (source_transfer_id) WHERE source_transfer_id IS NOT NULL;
```

约束：

```sql
ALTER TABLE transactions ADD CONSTRAINT ck_tx_refund_link
  CHECK (kind <> 'refund' OR related_transaction_id IS NOT NULL);
ALTER TABLE transactions ADD CONSTRAINT ck_tx_refund_not_self
  CHECK (related_transaction_id IS NULL OR related_transaction_id <> id);
ALTER TABLE transactions ADD CONSTRAINT ck_tx_refunded_range
  CHECK (refunded_minor >= 0);
```

> **`occurred_local_date` 的权威语义（D-05）**
> - 记账时**固化**：写入时按当时设备/用户时区计算一次，之后**永不自动改变**（用户改时区只影响"今天"的默认值，不重算历史）。
> - 所有"按日/按月/按周"的账务分组（日小计、月度统计、预算周期）**一律**使用 `occurred_local_date`，不用 `occurred_at` 换算。
> - `occurred_at` 保留用于精确时间展示、排序 tie-break 与跨端一致性校验。
> - 一致性约束：`occurred_local_date = (occurred_at + occurred_offset_minutes) 的日期部分`，由应用层在写入时计算并校验，服务端拒绝不一致的输入（`TIME_ANCHOR_MISMATCH`）。
> - DST 处理见 ACCOUNTING_RULES §9.2。

### 3.7 transfers

| 字段 | 类型 | 约束 | 说明 |
| --- | --- | --- | --- |
| id | text | PK | |
| user_id | uuid | FK NOT NULL | |
| from_account_id | text | FK accounts NOT NULL | |
| to_account_id | text | FK accounts NOT NULL | |
| amount_minor | bigint | NOT NULL CHECK > 0 | |
| **fee_minor** | bigint | NOT NULL DEFAULT 0 CHECK >= 0 | 统一命名为 `fee_minor`（旧命名已废弃） |
| fee_transaction_id | text | FK transactions NULL | 关联手续费支出交易 |
| occurred_at | timestamptz | NOT NULL | |
| occurred_local_date | date | NOT NULL | |
| occurred_tz | varchar(64) | NOT NULL | |
| occurred_offset_minutes | smallint | NOT NULL | |
| note | text | | |
| currency | char(3) | NOT NULL DEFAULT 'CNY' | |
| currency_scale | smallint | NOT NULL DEFAULT 2 | |
| version | integer | NOT NULL DEFAULT 1 | |
| origin_device_id | uuid | | |
| created_at / updated_at | timestamptz | NOT NULL | |
| server_updated_at | timestamptz | NOT NULL DEFAULT now() | |
| deleted_at | timestamptz | NULL | |

约束：

```sql
ALTER TABLE transfers ADD CONSTRAINT ck_transfers_distinct CHECK (from_account_id <> to_account_id);
ALTER TABLE transfers ADD CONSTRAINT ck_transfers_fee_link
  CHECK ((fee_minor = 0 AND fee_transaction_id IS NULL) OR (fee_minor > 0 AND fee_transaction_id IS NOT NULL));
```

索引：`idx_transfers_user_date (user_id, occurred_local_date DESC) WHERE deleted_at IS NULL`、`uq_transfers_fee_tx UNIQUE (fee_transaction_id) WHERE fee_transaction_id IS NOT NULL`。

> **循环外键说明（B-30）**：`transactions.source_transfer_id → transfers.id` 与 `transfers.fee_transaction_id → transactions.id` 构成环形引用。两端 DDL 的落地顺序为：先建两表不带该 FK → 再 `ALTER TABLE ADD CONSTRAINT`。
> **手续费一致性（C 类前置解决）**：`transfers.fee_minor` 与 `transactions.amount_minor`（被 `fee_transaction_id` 指向的行）**必须相等**。DB 层无法直接跨表 CHECK（PostgreSQL 需要触发器），因此约束分层落实：
> 1. **应用层**：服务端在写转账的同一事务内校验，不符返回 `FEE_INCONSISTENCY`；
> 2. **测试层**：属性测试断言 `Σ fee` 一致（TEST_PLAN §7）；
> 3. **PHASE-14 可选**：加 `CHECK` 触发器作为兜底。

### 3.8 budgets

| 字段 | 类型 | 约束 | 说明 |
| --- | --- | --- | --- |
| id | text | PK | |
| user_id | uuid | FK NOT NULL | |
| period | varchar(8) | NOT NULL CHECK in (monthly) | MVP 仅月度 |
| period_start | date | NOT NULL | 当月 1 日（用户本地日期口径） |
| category_id | text | FK categories NULL | NULL = 总预算 |
| amount_minor | bigint | NOT NULL CHECK > 0 | |
| currency | char(3) | NOT NULL DEFAULT 'CNY' | |
| currency_scale | smallint | NOT NULL DEFAULT 2 | |
| version | integer | NOT NULL DEFAULT 1 | |
| origin_device_id | uuid | | |
| created_at / updated_at | timestamptz | NOT NULL | |
| server_updated_at | timestamptz | NOT NULL DEFAULT now() | |
| deleted_at | timestamptz | NULL | |

索引：`uq_budgets_scope UNIQUE (user_id, period, period_start, COALESCE(category_id,'')) WHERE deleted_at IS NULL`。

### 3.9 change_log（服务端变更日志，**唯一增量游标来源**）

| 字段 | 类型 | 约束 | 说明 |
| --- | --- | --- | --- |
| seq | bigserial | PK | 全局单调，客户端 `sync_state.cursor` 的唯一依据（B-01） |
| user_id | uuid | FK NOT NULL | 拉取过滤 |
| entity | varchar(32) | NOT NULL CHECK in (account, category, transaction, transfer, budget, conflict) | |
| entity_id | text | NOT NULL | |
| operation | varchar(16) | NOT NULL CHECK in (upsert, delete) | |
| version | integer | NOT NULL | 变更后版本（conflict 行为其 status 版本的占位 0） |
| payload | jsonb | NOT NULL | 变更后完整快照（conflict 行只含摘要，见 SYNC §6.7） |
| device_id | uuid | NULL | 来源设备 |
| created_at | timestamptz | NOT NULL DEFAULT now() | |

索引：`idx_changelog_user_seq (user_id, seq)`、`idx_changelog_entity (entity, entity_id)`。

### 3.10 sync_conflicts（冲突记录，服务端权威）

| 字段 | 类型 | 约束 | 说明 |
| --- | --- | --- | --- |
| id | uuid | PK | |
| user_id | uuid | FK NOT NULL | |
| entity | varchar(32) | NOT NULL | |
| entity_id | text | NOT NULL | |
| client_op_id | uuid | NOT NULL | 触发冲突的 op |
| device_id | uuid | NOT NULL | 提交方设备 |
| base_version | integer | NOT NULL | 客户端提交基线 |
| server_version | integer | NOT NULL | 服务端当前版本（resolve 的 `base_version` 必须等于它） |
| local_payload | jsonb | NOT NULL | 客户端提交内容 |
| server_payload | jsonb | NOT NULL | 服务端当前内容 |
| **conflict_kind** | varchar(24) | NOT NULL DEFAULT 'field' CHECK in (field, delete_vs_update, restore_vs_delete) | 判定来源（SYNC §6.3） |
| **status** | varchar(24) | NOT NULL DEFAULT 'open' CHECK in (open, resolved_client, resolved_server, resolved_merged, dismissed, expired) | 与 SYNC §6.5 状态机一致 |
| **sync_model** | varchar(24) | NOT NULL DEFAULT 'server_authoritative' CHECK in (server_authoritative) | 冲突记录的同步模型（B-11） |
| resolution | varchar(16) | NULL CHECK in (client, server, merged) | |
| resolve_op_id | uuid | NULL | 解决动作的幂等键 |
| resolved_by_device_id | uuid | NULL | 谁解决的 |
| resolve_note | text | NULL | 用户备注（不外下发） |
| created_at | timestamptz | NOT NULL DEFAULT now() | |
| resolved_at | timestamptz | NULL | |

索引：`idx_conflicts_open (user_id, status)`、`uq_conflicts_open_entity UNIQUE (user_id, entity, entity_id) WHERE status = 'open'`、`idx_conflicts_created (user_id, created_at DESC)`。

### 3.11 idempotency_keys（幂等表）

| 字段 | 类型 | 约束 | 说明 |
| --- | --- | --- | --- |
| user_id | uuid | PK 组成 | |
| client_op_id | uuid | PK 组成 | |
| scope | varchar(24) | NOT NULL DEFAULT 'sync' CHECK in (sync, resolve, api) | 区分来源，避免键空间冲突 |
| batch_id | uuid | NULL | 所属批次 |
| payload_hash | char(64) | NOT NULL | SHA-256(payload)，用于 `IDEMPOTENCY_MISMATCH` 判定（O-11） |
| response_status | smallint | NOT NULL | 首次处理返回码 |
| response_body | jsonb | NOT NULL | 首次处理响应体（用于重放） |
| created_at | timestamptz | NOT NULL DEFAULT now() | 保留 30 天 |

主键：`(user_id, client_op_id)`。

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
| meta | jsonb | **不含金额与备注原文** |
| created_at | timestamptz | |

## 4. 客户端本地表结构（SQLite / Drift）— 字段级 DDL（B-22）

### 4.0 与服务端的差异总表

| 项 | 客户端 | 原因 |
| --- | --- | --- |
| 不建表 | users、devices、refresh_sessions、change_log、sync_conflicts、audit_logs、idempotency_keys | 服务端域 |
| 业务表 `user_id` | `TEXT NOT NULL` | 匿名期存 `local_user_uuid`（SYNC §8.1） |
| 时间列 | `INTEGER`（UTC 毫秒） | SQLite 无原生时间类型 |
| `*_local_date` | `TEXT` `YYYY-MM-DD` | 本地日期锚点 |
| `version` | `INTEGER DEFAULT 0`，只读镜像 | 本地不自增（V-01） |
| 额外列 | `local_revision`、`sync_base_version`、`server_updated_at` | 本地版本 / 同步基线 / LWW 镜像 |
| `refunded_minor` | `INTEGER DEFAULT 0` | 派生缓存，由本地按未删除退款重算 |
| jsonb 列 | `TEXT`（JSON 字符串） | |
| 额外表 | outbox、sync_state、conflicts、app_settings | 同步与本地状态 |

### 4.1 accounts（本地）

```sql
CREATE TABLE accounts (
  id                      TEXT    NOT NULL PRIMARY KEY,
  user_id                 TEXT    NOT NULL,
  name                    TEXT    NOT NULL,
  kind                    TEXT    NOT NULL CHECK (kind IN ('cash','debit_card','credit_card','e_wallet','investment','loan')),
  currency                TEXT    NOT NULL DEFAULT 'CNY',
  currency_scale          INTEGER NOT NULL DEFAULT 2 CHECK (currency_scale BETWEEN 0 AND 4),
  opening_balance_minor   INTEGER NOT NULL DEFAULT 0,
  credit_limit_minor      INTEGER          CHECK (credit_limit_minor IS NULL OR credit_limit_minor >= 0),
  statement_day           INTEGER          CHECK (statement_day IS NULL OR statement_day BETWEEN 1 AND 28),
  repayment_day           INTEGER          CHECK (repayment_day IS NULL OR repayment_day BETWEEN 1 AND 28),
  icon                    TEXT,
  color                   TEXT,
  remark                  TEXT,
  sort_order              INTEGER NOT NULL DEFAULT 0,
  is_archived             INTEGER NOT NULL DEFAULT 0 CHECK (is_archived IN (0,1)),
  include_in_net_worth    INTEGER NOT NULL DEFAULT 1 CHECK (include_in_net_worth IN (0,1)),
  version                 INTEGER NOT NULL DEFAULT 0,
  sync_base_version       INTEGER NOT NULL DEFAULT 0,
  local_revision          INTEGER NOT NULL DEFAULT 1,
  origin_device_id        TEXT,
  server_updated_at       INTEGER NOT NULL DEFAULT 0,
  created_at              INTEGER NOT NULL,
  updated_at              INTEGER NOT NULL,
  deleted_at              INTEGER
);
CREATE UNIQUE INDEX uq_accounts_user_name  ON accounts (user_id, name) WHERE deleted_at IS NULL;
CREATE INDEX        idx_accounts_sort      ON accounts (user_id, sort_order) WHERE deleted_at IS NULL;
CREATE INDEX        idx_accounts_pending   ON accounts (sync_base_version, local_revision);
```

### 4.2 categories（本地）

```sql
CREATE TABLE categories (
  id                      TEXT    NOT NULL PRIMARY KEY,
  user_id                 TEXT    NOT NULL,
  parent_id               TEXT             REFERENCES categories(id),
  parent_key              TEXT    NOT NULL DEFAULT '',      -- IFNULL(parent_id,'')，用于唯一索引
  name                    TEXT    NOT NULL,
  kind                    TEXT    NOT NULL CHECK (kind IN ('income','expense')),
  icon                    TEXT,
  color                   TEXT,
  sort_order              INTEGER NOT NULL DEFAULT 0,
  is_system               INTEGER NOT NULL DEFAULT 0 CHECK (is_system IN (0,1)),
  is_hidden               INTEGER NOT NULL DEFAULT 0 CHECK (is_hidden IN (0,1)),
  version                 INTEGER NOT NULL DEFAULT 0,
  sync_base_version       INTEGER NOT NULL DEFAULT 0,
  local_revision          INTEGER NOT NULL DEFAULT 1,
  origin_device_id        TEXT,
  server_updated_at       INTEGER NOT NULL DEFAULT 0,
  created_at              INTEGER NOT NULL,
  updated_at              INTEGER NOT NULL,
  deleted_at              INTEGER,
  CHECK (parent_id IS NULL OR parent_id <> id)
);
CREATE UNIQUE INDEX uq_categories_scope ON categories (user_id, parent_key, name) WHERE deleted_at IS NULL;
CREATE INDEX        idx_categories_parent ON categories (user_id, parent_key, sort_order) WHERE deleted_at IS NULL;
```

### 4.3 transactions（本地）

```sql
CREATE TABLE transactions (
  id                        TEXT    NOT NULL PRIMARY KEY,
  user_id                   TEXT    NOT NULL,
  kind                      TEXT    NOT NULL CHECK (kind IN ('expense','income','refund')),
  amount_minor              INTEGER NOT NULL CHECK (amount_minor > 0),
  account_id                TEXT    NOT NULL REFERENCES accounts(id),
  category_id               TEXT             REFERENCES categories(id),
  category_name_snapshot    TEXT,
  occurred_at               INTEGER NOT NULL,
  occurred_local_date       TEXT    NOT NULL,              -- YYYY-MM-DD
  occurred_tz               TEXT    NOT NULL,
  occurred_offset_minutes   INTEGER NOT NULL CHECK (occurred_offset_minutes BETWEEN -840 AND 840),
  note                      TEXT,
  payee                     TEXT,
  refunded_minor            INTEGER NOT NULL DEFAULT 0 CHECK (refunded_minor >= 0),
  related_transaction_id    TEXT             REFERENCES transactions(id),
  source_transfer_id        TEXT,
  currency                  TEXT    NOT NULL DEFAULT 'CNY',
  currency_scale            INTEGER NOT NULL DEFAULT 2,
  version                   INTEGER NOT NULL DEFAULT 0,
  sync_base_version         INTEGER NOT NULL DEFAULT 0,
  local_revision            INTEGER NOT NULL DEFAULT 1,
  origin_device_id          TEXT,
  server_updated_at         INTEGER NOT NULL DEFAULT 0,
  created_at                INTEGER NOT NULL,
  updated_at                INTEGER NOT NULL,
  deleted_at                INTEGER,
  CHECK (kind <> 'refund' OR related_transaction_id IS NOT NULL),
  CHECK (related_transaction_id IS NULL OR related_transaction_id <> id)
);
CREATE INDEX idx_tx_user_date    ON transactions (user_id, occurred_local_date DESC, occurred_at DESC) WHERE deleted_at IS NULL;
CREATE INDEX idx_tx_account_date ON transactions (account_id, occurred_local_date DESC) WHERE deleted_at IS NULL;
CREATE INDEX idx_tx_category     ON transactions (user_id, category_id) WHERE deleted_at IS NULL;
CREATE INDEX idx_tx_related      ON transactions (related_transaction_id) WHERE related_transaction_id IS NOT NULL;
CREATE INDEX idx_tx_month        ON transactions (user_id, occurred_local_date, kind) WHERE deleted_at IS NULL;
```

### 4.4 transfer 相关（本地）

```sql
CREATE TABLE transfers (
  id                       TEXT    NOT NULL PRIMARY KEY,
  user_id                  TEXT    NOT NULL,
  from_account_id          TEXT    NOT NULL REFERENCES accounts(id),
  to_account_id            TEXT    NOT NULL REFERENCES accounts(id),
  amount_minor             INTEGER NOT NULL CHECK (amount_minor > 0),
  fee_minor                INTEGER NOT NULL DEFAULT 0 CHECK (fee_minor >= 0),
  fee_transaction_id       TEXT             REFERENCES transactions(id),
  occurred_at              INTEGER NOT NULL,
  occurred_local_date      TEXT    NOT NULL,
  occurred_tz              TEXT    NOT NULL,
  occurred_offset_minutes  INTEGER NOT NULL,
  note                     TEXT,
  currency                 TEXT    NOT NULL DEFAULT 'CNY',
  currency_scale           INTEGER NOT NULL DEFAULT 2,
  version                  INTEGER NOT NULL DEFAULT 0,
  sync_base_version        INTEGER NOT NULL DEFAULT 0,
  local_revision           INTEGER NOT NULL DEFAULT 1,
  origin_device_id         TEXT,
  server_updated_at        INTEGER NOT NULL DEFAULT 0,
  created_at               INTEGER NOT NULL,
  updated_at               INTEGER NOT NULL,
  deleted_at               INTEGER,
  CHECK (from_account_id <> to_account_id),
  CHECK ((fee_minor = 0 AND fee_transaction_id IS NULL) OR (fee_minor > 0 AND fee_transaction_id IS NOT NULL))
);
CREATE INDEX idx_transfers_user_date ON transfers (user_id, occurred_local_date DESC) WHERE deleted_at IS NULL;
CREATE UNIQUE INDEX uq_transfers_fee_tx ON transfers (fee_transaction_id) WHERE fee_transaction_id IS NOT NULL;
```

> 本地 `transactions.source_transfer_id` 不加 FK 约束（避免迁移期循环依赖），由应用层维护；服务端同理见 §3.7。

### 4.5 budgets（本地）

```sql
CREATE TABLE budgets (
  id                  TEXT    NOT NULL PRIMARY KEY,
  user_id             TEXT    NOT NULL,
  period              TEXT    NOT NULL CHECK (period IN ('monthly')),
  period_start        TEXT    NOT NULL,       -- YYYY-MM-01
  category_id         TEXT             REFERENCES categories(id),
  category_key        TEXT    NOT NULL DEFAULT '',
  amount_minor        INTEGER NOT NULL CHECK (amount_minor > 0),
  currency            TEXT    NOT NULL DEFAULT 'CNY',
  currency_scale      INTEGER NOT NULL DEFAULT 2,
  version             INTEGER NOT NULL DEFAULT 0,
  sync_base_version   INTEGER NOT NULL DEFAULT 0,
  local_revision      INTEGER NOT NULL DEFAULT 1,
  origin_device_id    TEXT,
  server_updated_at   INTEGER NOT NULL DEFAULT 0,
  created_at          INTEGER NOT NULL,
  updated_at          INTEGER NOT NULL,
  deleted_at          INTEGER
);
CREATE UNIQUE INDEX uq_budgets_scope ON budgets (user_id, period, period_start, category_key) WHERE deleted_at IS NULL;
```

### 4.6 outbox（本地，B-09 / B-10 / B-16）

```sql
CREATE TABLE outbox (
  id                  INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT,
  client_op_id        TEXT    NOT NULL UNIQUE,
  user_id             TEXT    NOT NULL,             -- 匿名期 = local_user_uuid；合并时批量改写
  entity              TEXT    NOT NULL CHECK (entity IN ('account','category','transaction','transfer','budget')),
  entity_id           TEXT    NOT NULL,
  operation           TEXT    NOT NULL CHECK (operation IN ('upsert','delete')),
  payload             TEXT    NOT NULL,             -- 变更后完整快照 JSON
  base_payload        TEXT,                         -- 变更前基线快照 JSON（新建为 NULL）
  base_version        INTEGER NOT NULL,             -- 取自 sync_base_version
  restore_epoch       INTEGER NOT NULL DEFAULT 0,   -- 删除→恢复次数，防折叠误判（B-08）
  device_id           TEXT    NOT NULL,
  state               TEXT    NOT NULL DEFAULT 'pending'
                      CHECK (state IN ('pending','inflight','failed_visible','blocked')),
  attempt_count       INTEGER NOT NULL DEFAULT 0,
  last_error_code     TEXT,
  next_retry_at       INTEGER NOT NULL DEFAULT 0,
  created_at          INTEGER NOT NULL
);
CREATE INDEX idx_outbox_send ON outbox (state, next_retry_at, id);
CREATE INDEX idx_outbox_entity ON outbox (entity, entity_id, state);
```

### 4.7 sync_state（单行，`id = 1`）

```sql
CREATE TABLE sync_state (
  id                  INTEGER NOT NULL PRIMARY KEY CHECK (id = 1),
  cursor              INTEGER NOT NULL DEFAULT 0,   -- change_log.seq 水位（唯一增量游标）
  device_id           TEXT,
  user_id             TEXT,                         -- NULL = 匿名
  local_user_uuid     TEXT    NOT NULL,             -- 匿名本地标识（永不变更）
  phase               TEXT    NOT NULL DEFAULT 'idle'
                      CHECK (phase IN ('idle','running','backoff','idle_with_errors','suspended','migrating')),
  last_push_at        INTEGER,
  last_pull_at        INTEGER,
  last_success_at     INTEGER,
  pending_count       INTEGER NOT NULL DEFAULT 0,
  error_count         INTEGER NOT NULL DEFAULT 0,
  conflict_count      INTEGER NOT NULL DEFAULT 0,
  last_error_code     TEXT,
  runner_lock_owner   TEXT                          -- 单实例写入保护（Windows 多进程）
);
```

### 4.8 conflicts（本地镜像，B-11）

```sql
CREATE TABLE conflicts (
  conflict_id           TEXT    NOT NULL PRIMARY KEY,   -- 等于服务端 sync_conflicts.id
  entity                TEXT    NOT NULL,
  entity_id             TEXT    NOT NULL,
  status                TEXT    NOT NULL DEFAULT 'open'
                        CHECK (status IN ('open','resolved_client','resolved_server','resolved_merged','dismissed','expired')),
  conflict_kind         TEXT    NOT NULL CHECK (conflict_kind IN ('field','delete_vs_update','restore_vs_delete')),
  base_version          INTEGER NOT NULL,
  server_version        INTEGER NOT NULL,
  local_payload         TEXT,
  server_payload        TEXT,
  server_updated_at     INTEGER NOT NULL DEFAULT 0,
  created_at            INTEGER NOT NULL,
  resolved_at           INTEGER,
  seen_at               INTEGER
);
CREATE UNIQUE INDEX uq_conflicts_open_entity ON conflicts (entity, entity_id) WHERE status = 'open';
CREATE INDEX idx_conflicts_status ON conflicts (status, created_at DESC);
```

### 4.9 app_settings（单行）

```sql
CREATE TABLE app_settings (
  id                  INTEGER NOT NULL PRIMARY KEY CHECK (id = 1),
  theme_mode          TEXT    NOT NULL DEFAULT 'system' CHECK (theme_mode IN ('light','dark','system')),
  locale              TEXT    NOT NULL DEFAULT 'zh-CN',
  currency_symbol     TEXT    NOT NULL DEFAULT '¥',
  currency_scale      INTEGER NOT NULL DEFAULT 2,
  week_start          INTEGER NOT NULL DEFAULT 1 CHECK (week_start IN (1,7)),  -- 1=周一 7=周日
  time_zone           TEXT    NOT NULL,                   -- 客户端生效 IANA 时区（与服务端一致）
  time_zone_override  TEXT,                               -- 离线改动待提交时的临时值
  sync_enabled        INTEGER NOT NULL DEFAULT 1 CHECK (sync_enabled IN (0,1)),
  api_base_url        TEXT,                               -- NULL = 内置默认；P1 才允许用户自定义
  last_account_id     TEXT,
  last_category_id    TEXT,
  onboarding_done     INTEGER NOT NULL DEFAULT 0,
  schema_version      INTEGER NOT NULL
);
```

### 4.10 Windows / Android 本地文件路径（B-Windows）

| 平台 | 数据库路径 | 说明 |
| --- | --- | --- |
| Android | `getApplicationSupportDirectory()/ledger.db` | 应用私有目录，`android:allowBackup="false"`，排除 `no_backup` |
| Windows | `%LOCALAPPDATA%\Ledger\data\ledger.db` | **不是** `%APPDATA%`（漫游配置目录不适合放数据库，且会被企业策略同步） |
| Windows（便携 ZIP） | `<解压目录>\data\ledger.db`（可选，需用户显式选择） | 与安装版**互不共享**，见 §7.3 |

**Windows 单实例写入约束（B-Windows）**：
1. 应用启动时获取命名互斥体 `Global\LedgerDb.<hash(数据目录)>`；失败则聚焦已存在实例并退出；
2. 数据库文件旁写 `ledger.lock`，持独占文件锁，防止两个进程/两份安装同时写同一目录；
3. SQLite 打开时使用 `busy_timeout=5000`、`journal_mode=WAL`、`synchronous=NORMAL`、`foreign_keys=ON`；
4. WAL 备份必须使用 **`sqlite3_backup` API 或 `VACUUM INTO`**，**禁止**直接复制 `.db` 文件（WAL 内容不在主文件中，直接复制会丢最近事务）。

## 5. 关键 SQL（服务端余额聚合）

> 余额为派生值；**所有分组一律基于 `occurred_local_date`**（不是时间戳换算）。
>
> **净资产（INV-08）不在 SQL 中求和**：`net_worth` 由应用层按 `Σ_{deleted_at IS NULL AND include_in_net_worth = true} balance(a)` 计算（ACCOUNTING_RULES §0）。下表只产出每账户 `balance_minor`，**不**产出 `net_worth`，避免把"负债取 max(0,-balance)"这类错误固化进 SQL。若需要 SQL 版本，必须额外带 `include_in_net_worth` 过滤且**不做**多余符号转换。

```sql
WITH effects AS (
  SELECT account_id,  amount_minor AS delta FROM transactions
    WHERE user_id = :uid AND kind IN ('income','refund') AND deleted_at IS NULL
  UNION ALL
  SELECT account_id, -amount_minor FROM transactions
    WHERE user_id = :uid AND kind = 'expense' AND deleted_at IS NULL
  UNION ALL
  SELECT from_account_id, -amount_minor FROM transfers
    WHERE user_id = :uid AND deleted_at IS NULL
  UNION ALL
  SELECT to_account_id,   amount_minor FROM transfers
    WHERE user_id = :uid AND deleted_at IS NULL
  UNION ALL  -- 手续费：从转出账户扣，计入支出（若已由 source_transfer_id 交易表达则不重复计算，见下方说明）
  SELECT NULL::text, 0 WHERE false
)
SELECT a.id, a.currency, a.currency_scale,
       a.opening_balance_minor + COALESCE(SUM(e.delta), 0) AS balance_minor
FROM accounts a LEFT JOIN effects e ON e.account_id = a.id
WHERE a.user_id = :uid AND a.deleted_at IS NULL
GROUP BY a.id, a.currency, a.currency_scale, a.opening_balance_minor;
```

> **手续费不重复计算**：转账手续费由**独立的 `transactions` 行**（`kind='expense'`，`source_transfer_id` 指向转账）表达，已在第一个分支计入；`transfers.fee_minor` **不**再次扣减。这是 `fee_minor` 与 `fee_transaction_id` 必须一致的原因。

月度统计（本地日期口径）：

```sql
SELECT
  SUM(CASE WHEN kind='income'  THEN amount_minor ELSE 0 END)
  - SUM(CASE WHEN kind='expense' THEN amount_minor ELSE 0 END)
  + SUM(CASE WHEN kind='refund'  THEN amount_minor ELSE 0 END) AS net_minor
FROM transactions
WHERE user_id = :uid AND deleted_at IS NULL
  AND occurred_local_date >= :month_start
  AND occurred_local_date <  :next_month_start;
```

## 6. 数据保留与清理

| 数据 | 保留策略 |
| --- | --- |
| 软删除记录 | 180 天后由离线任务物理清理（服务端）；客户端不清理 |
| change_log | 90 天；客户端游标早于最小 seq 强制 bootstrap |
| sync_conflicts | 90 天（`status='open'` 的超期改 `expired` 后再清理） |
| idempotency_keys | 30 天 |
| audit_logs | 180 天 |
| refresh_sessions | 过期 7 天后清理 |

## 7. 平台与本地存储约束

### 7.1 时区与 DST

- 全部 IANA 时区（`timezone` 包，D-09 决策），**不自行实现 UTC 偏移算法**。
- DST **gap**（春季前跳，如 `02:30` 不存在）：取跳变后的第一个有效时刻（`02:00→03:00` 记 `03:00`），并在 UI 标注"该时刻因夏令时不存在，已顺延"。
- DST **fold**（秋季回拨，`01:30` 出现两次）：取**第一次**出现（较早的 UTC），并在 UI 标注歧义。
- 上述规则同时写入 ACCOUNTING_RULES §9.2，两端实现必须一致（共享夹具测试）。

### 7.2 Android 备份配置

- `AndroidManifest.xml`：`android:allowBackup="false"`、`android:fullBackupContent="false"`（Android 12+ 用 `android:dataExtractionRules`），显式禁止系统自动备份数据库，避免明文库进入 Google 云备份。
- 用户主动导出/备份走应用内 UI（PHASE-16）。

### 7.3 Windows 分发与数据目录

| 分发方式 | 默认数据目录 | 迁移要求 |
| --- | --- | --- |
| ZIP（MVP 首发，D-08） | `%LOCALAPPDATA%\Ledger\data\ledger.db` | 覆盖安装保留数据；首次运行检测旧目录 |
| MSIX（P1 扩展） | `%LOCALAPPDATA%\Packages\<PublisherId>\LocalState\data\ledger.db` | 必须在首启检测 ZIP 版目录并**复制迁移** |

> 迁移规则：检测到目标库不存在而旧库存在 → 用 `VACUUM INTO` 复制 → 校验页数与 `schema_version` → 成功后保留旧库 30 天。禁止原地共享同一文件（两个路径同时打开会造成锁冲突）。

### 7.4 Windows 本地数据库加密的真实边界（D-06）

| 事实 | 结论 |
| --- | --- |
| SQLCipher 在 Windows 需要原生 `sqlcipher` DLL，SQLite3MultipleCiphers / sqlcipher_flutter_libs 的支持度与 Drift 版本耦合 | **未验证**，MVP 不承诺 |
| `sqlite3_flutter_libs` / `sqlcipher_flutter_libs` 在 Windows 的二进制分发依赖发布方 | 需 PHASE-09 实测 |
| 即便全库加密，进程内存中仍有明文金额 | 加密只防"离线窃取文件"，不防内存取证 |
| DPAPI 只能保护密钥，不能保护文件本身 | Windows 安全存储强度 ≈ 当前用户账户强度 |

**MVP 结论**：Windows 端数据库**不加密**，明确记录残余风险（设备被他人登录同一账户即可读取）；令牌用 `flutter_secure_storage`（DPAPI），导出/备份文件提供加密选项的**风险提示**（D-07）。PHASE-09 必须先做可行性验证，通过后才可在文档中声称"跨平台加密完成"。

## 8. 待确认（PHASE-03 必须关闭）

| ID | 事项 | 当前结论 |
| --- | --- | --- |
| Q-01 | 主数据库 PostgreSQL | **已决**（D-01），ADR-001 → Accepted |
| Q-09 | 余额缓存列 | 不增加，保持派生 |
| Q-11 | 单设备多账号切换策略 | OPEN（PHASE-13 前关闭） |
| — | `categories` 表达式索引在 SQLite 的写法 | PHASE-09 实测（见 §1.2） |
| — | 手续费一致性是否加触发器 | PHASE-14 评估（见 §3.7） |
