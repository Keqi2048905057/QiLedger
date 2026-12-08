# ADR-001：技术栈与主数据库选型

| 字段 | 内容 |
| --- | --- |
| ADR 编号 | ADR-001 |
| 标题 | 技术栈冻结与主数据库（PostgreSQL vs MySQL）选型 |
| 状态 | **Proposed（待人工确认）** |
| 决策者 | 项目发起人（人工） |
| 提出 | 首席架构师（本初始轮） |
| 日期 | 2026-12-08 |
| 关联文档 | PROJECT_PLAN §9/§10、ARCHITECTURE、DATABASE、OPEN_QUESTIONS Q-01 |

---

## 1. 背景

Ledger 是 Android + Windows 双端记账软件，客户端 Flutter/Dart，服务端 Python/FastAPI，需要 Offline-first 同步（Outbox、增量游标、幂等、版本检测、冲突留痕）。云端数据库不仅承担常规 CRUD，还承担**变更日志分发**与**冲突记录存储**两项对数据库特性有明显要求的职责。

项目要求："PostgreSQL 与 MySQL 必须在架构阶段进行适用性比较，并记录最终选择及原因。" 本 ADR 即为该比较的正式载体。

## 2. 可变更技术栈清单（冻结结论）

### 2.1 已确认（不得擅自更换）

| 层 | 技术 | 说明 |
| --- | --- | --- |
| 客户端语言/框架 | Flutter + Dart 3 | 单代码库覆盖 Android / Windows |
| 状态管理 | Riverpod | 编译期安全的依赖注入与状态 |
| 路由 | GoRouter | 声明式路由、支持深链 |
| 本地库 | SQLite + Drift | 响应式、类型安全、支持事务与隔离线程 |
| 网络 | Dio | 拦截器、重试、取消 |
| 图表 | fl_chart | 统计图表 |
| 服务端 | Python + FastAPI | 异步、依赖注入、OpenAPI 自动生成 |
| ORM/迁移 | SQLAlchemy + Alembic | 成熟生态、显式迁移 |
| 部署 | Docker + Compose + Nginx + HTTPS | 单机可复现部署 |
| 测试 | Pytest / flutter_test / Apifox | 分层测试 |

### 2.2 待评审才可变更（变更须走 ADR-002 及以后编号）

- 主数据库（本 ADR 决定）
- 客户端与本地库之间的加密方案（SQLCipher）
- 认证令牌形态（JWT + Refresh 的具体实现）
- Windows 分发形态

### 2.3 明确禁止的"新技术引入"

不得为了新颖性引入：GraphQL、gRPC、Kafka/消息队列、Kubernetes、微服务拆分、CRDT 库、NoSQL 主库（Mongo/Redis 作为主存储）、WebSocket 实时同步（MVP）。若未来需要，必须先提出 ADR 并说明"解决了哪个已证实的痛点"。

## 3. 数据库选型比较

### 3.1 评估维度与权重

| 维度 | 权重 | 说明 |
| --- | --- | --- |
| 事务与并发控制 | 15% | 同步写入的并发正确性、隔离级别表现 |
| 结构化 + 半结构化混合能力 | 20% | 变更日志/冲突快照需要存储 JSON |
| 索引能力（含部分索引、表达式索引） | 15% | 软删除唯一约束、UUID、时间范围查询 |
| 类型系统严谨度 | 15% | 金额用 BIGINT、UUID、时区时间 |
| Python 生态契合度 | 10% | SQLAlchemy/Alembic/FastAPI 支持成熟度 |
| 运维与部署简易度 | 15% | Docker 镜像、备份、升级 |
| 许可与长期成本 | 10% | 许可证风险 |

### 3.2 对比表

| 维度 | PostgreSQL 16 | MySQL 8.x | 结论 |
| --- | --- | --- | --- |
| UUID 主键 | 原生 `uuid` 类型（16 字节），`gen_random_uuid()` 内建 | `BINARY(16)` 或 `CHAR(36)`；8.0 无原生 UUID 类型 | PG 优 |
| 时间类型 | `TIMESTAMPTZ` 原生支持时区语义 | `TIMESTAMP` 受 `time_zone` 会话参数影响，易踩坑 | PG 明显优 |
| JSON 存储 | `jsonb` 二进制 + GIN 索引 + 路径查询与包含运算 | `JSON` 文本 / 8.0 `JSON` 算法优化，但索引表达力弱于 jsonb | PG 优 |
| 部分索引 / 表达式索引 | 完整支持 `CREATE INDEX ... WHERE deleted_at IS NULL` | 不支持部分索引（仅前缀索引、生成列近似） | PG 显著优 |
| 软删除唯一约束 | 部分唯一索引一行解决 | 需生成列 trick（`deleted_flag` + 复合唯一） | PG 优 |
| 并发写入 | MVCC，`READ COMMITTED` 下 `SELECT ... FOR UPDATE`/`ON CONFLICT` 稳定 | MVCC + 间隙锁，死锁模式不同，需更谨慎 | PG 略优 |
| Upsert | `INSERT ... ON CONFLICT ... DO UPDATE/NOTHING RETURNING` | `INSERT ... ON DUPLICATE KEY UPDATE`（8.0 有 `RETURNING` 缺失，需额外查询） | PG 优（幂等写入更简洁） |
| 序列与游标 | `BIGSERIAL` / `GENERATED ALWAYS AS IDENTITY` | `AUTO_INCREMENT`（实例重启后 MySQL 8 已持久化） | 平 |
| 全文检索 | `tsvector` + GIN | 内置全文索引 | 平（MVP 不需要） |
| SQLAlchemy 支持 | 一等公民，`dialects.postgresql` 特性全 | 支持良好 | 平 |
| Alembic 迁移 | 支持良好；PG 的部分索引/表达式索引能完整表达 | 部分特性无法表达 | PG 优 |
| 运维复杂度 | 单容器即可；备份 `pg_dump`/`pg_basebackup` | 单容器即可；`mysqldump` | 平 |
| 许可 | PostgreSQL License（宽松类 MIT/BSD） | GPLv2（服务端使用无强制传染，但企业评估时常被关注） | PG 略优 |
| 社区与文档 | 极强 | 极强 | 平 |

### 3.3 关键差异说明（针对本项目）

1. **软删除唯一约束是硬需求**：分类名、账户名在用户域内唯一，但删除后可重建同名。PostgreSQL 部分唯一索引 `CREATE UNIQUE INDEX ... ON categories(user_id, parent_id, name) WHERE deleted_at IS NULL` 一行实现；MySQL 需引入生成列（`is_deleted` + 复合唯一键），在应用层和迁移脚本上都要额外维护。**这是决定性的。**
2. **同步冲突记录需要 JSONB**：冲突快照（本地字段值 vs 服务端字段值）是典型的半结构化数据，PostgreSQL 可用 GIN 索引与 `@>` 操作符做诊断查询，便于 PHASE-15 排查。MySQL 的 JSON 索引表达力不足以低成本实现同等查询。
3. **时区行为确定性**：客户端分布多时区（未来家庭共享），`TIMESTAMPTZ` 避免会话语义带来的隐性错误。
4. **幂等写入**：`ON CONFLICT DO NOTHING RETURNING` 使"重复请求返回首次结果"的实现只需一条 SQL，减少事务与竞态面。

### 3.4 结论

**建议主数据库采用 PostgreSQL 16。** 理由优先级：部分索引（软删除）> JSONB（冲突记录）> TIMESTAMPTZ（时区确定性）> ON CONFLICT 语义。

**反向选择条件**（若出现以下情况需重开本 ADR）：部署环境仅支持 MySQL 且无法运行容器；团队已有 MySQL 运维体系且迁移成本显著高于收益；PostgreSQL 在目标 VPS 上资源占用不可接受（实测 > 512MB 常驻而无法调优）。

## 4. 决策

| 项 | 决策 | 状态 |
| --- | --- | --- |
| 主数据库 | PostgreSQL 16（`postgres:16-alpine` 镜像） | **待人工确认** |
| 客户端本地库 | SQLite（`package:sqlite3` + `drift/native`，Drift ≥ 2.32 无需 `sqlite3_flutter_libs`） | 已确认 |
| 金额类型 | `BIGINT`（`amount_minor`） | 已确认 |
| ID 类型 | UUIDv7 字符串（API 层）/ `uuid` 类型（PG），客户端 SQLite 存 `TEXT` | 已确认 |
| 时间类型 | PG `TIMESTAMPTZ`；客户端 SQLite 存 `INTEGER`（UTC 毫秒） | 已确认 |
| 字符集/排序 | UTF8，`C` 或 `en_US.utf8`（需与排序需求一致） | 待 PHASE-03 定 |

## 5. 后果

**正面**

- 软删除唯一约束、冲突记录、增量游标全部有原生支持，减少防御性代码量。
- SQLAlchemy 一等支持，Alembic 能完整表达索引与约束，模型与迁移漂移风险更低。

**负面/成本**

- 运维人员需熟悉 PG（`pg_dump`、`pg_stat_activity` 排查）。
- 镜像体积略大于 MySQL（alpine 版本差距可接受）。
- 若部署环境受限需重做 DATABASE.md 中的部分索引与 JSONB 段落。

## 6. 实施约束（写入 DATABASE.md / PHASE-03 验收）

1. 所有唯一约束几乎为"部分唯一索引 + `WHERE deleted_at IS NULL`"。
2. 冲突记录使用 `jsonb` + GIN 索引。
3. 所有时间字段 `TIMESTAMPTZ`，应用层统一 UTC。
4. 所有金额 `BIGINT`，禁止 `NUMERIC` 兜底浮点业务运算。
5. 迁移脚本禁止 `DROP COLUMN`（改为先加后迁、后续版本清理）。

## 7. 参考

- Drift 官方：Native Drift (cross-platform) — https://drift.simonbinder.eu/platforms/vm/ （Drift ≥ 2.32 原生平台无需额外原生依赖）
- SQLite JSONB：https://sqlite.org/jsonb.html
- PostgreSQL 官方 JSON 类型与部分索引文档
- JSON vs JSONB 对比：https://www.dbvis.com/thetable/json-vs-jsonb-in-postgresql-a-complete-comparison/