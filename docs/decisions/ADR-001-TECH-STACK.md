# ADR-001：技术栈与主数据库选型

| 字段 | 内容 |
| --- | --- |
| ADR 编号 | ADR-001 |
| 标题 | 技术栈冻结与主数据库（PostgreSQL vs MySQL）选型 |
| 状态 | **Accepted（已由发起人确认，2026-12-08）** |
| 决策者 | 项目发起人（人工） |
| 提出 | 首席架构师（PHASE-00 初始轮） |
| 更新 | PHASE-00-R1（2026-12-08）：状态由 Proposed → Accepted；补充部署前验证要求 |
| 日期 | 2026-12-08 |
| 关联文档 | PROJECT_PLAN §9/§10、ARCHITECTURE、DATABASE v2.0、DECISION_LOG D-01 |

---

## 1. 背景

Ledger 是 Android + Windows 双端记账软件，客户端 Flutter/Dart，服务端 Python/FastAPI，需要 Offline-first 同步（Outbox、`change_log.seq` 增量游标、幂等、版本检测、三向合并、冲突留痕）。云端数据库不仅承担常规 CRUD，还承担**变更日志分发**与**冲突记录存储**两项对数据库特性有明显要求的职责。

项目要求："PostgreSQL 与 MySQL 必须在架构阶段进行适用性比较，并记录最终选择及原因。" 本 ADR 即为该比较的正式载体。

## 2. 技术栈清单

### 2.1 已确认（不得擅自更换）

| 层 | 技术 | 说明 |
| --- | --- | --- |
| 客户端语言/框架 | Flutter + Dart 3 | 单代码库覆盖 Android / Windows |
| 状态管理 | Riverpod（`flutter_riverpod` + `riverpod_generator`） | 编译期安全的依赖注入与状态 |
| 路由 | GoRouter | 声明式路由、深链 |
| 本地库 | SQLite + Drift（`drift`/`drift_dev`/`package:sqlite3`） | 响应式、类型安全、事务 |
| 网络 | Dio | 拦截器、重试、取消 |
| 图表 | fl_chart | 统计图表 |
| 服务端 | Python + FastAPI | 异步、依赖注入、OpenAPI |
| ORM/迁移 | SQLAlchemy + Alembic（`backend/alembic/`） | 成熟生态、显式迁移 |
| 主数据库 | **PostgreSQL 16** | D-01 已确认 |
| 部署 | Docker + Compose + Nginx + HTTPS | 单机可复现 |
| 测试 | Pytest / `dart test` / `flutter test` / Apifox | 分层测试 |

### 2.2 待评审才可变更（须走新 ADR）

- 数据库加密方案（SQLCipher，P1，D-06）
- 认证令牌形态细节（JWT 算法、会话存储）
- Windows 分发形态（ZIP 首发已定，MSIX 扩展，D-08）

### 2.3 明确禁止的"新技术引入"

不得为新颖性引入：GraphQL、gRPC、Kafka/消息队列、Kubernetes、微服务拆分、CRDT 库、NoSQL 主库、WebSocket 实时同步（MVP）。

### 2.4 已登记的新增依赖（D-09）

| 依赖 | 用途 | 状态 |
| --- | --- | --- |
| `timezone` | IANA 时区数据库 | 已确认需引入，PHASE-06 审批版本 |
| `flutter_timezone` | 读取设备时区 IANA 名 | 已确认需引入，PHASE-06 审批版本 |

> **禁止**自写 UTC 偏移算法替代完整时区数据库（D-09）。

## 3. 数据库选型比较

### 3.1 评估维度与权重

| 维度 | 权重 | 说明 |
| --- | --- | --- |
| 事务与并发控制 | 15% | 同步写入的并发正确性 |
| 结构化 + 半结构化混合能力 | 20% | 变更日志/冲突快照需存 JSON |
| 索引能力（部分索引、表达式索引） | 15% | 软删除唯一约束 |
| 类型系统严谨度 | 15% | BIGINT 金额、UUID、时区时间 |
| Python 生态契合度 | 10% | SQLAlchemy/Alembic 支持 |
| 运维与部署简易度 | 15% | Docker 镜像、备份、升级 |
| 许可与长期成本 | 10% | 许可证风险 |

### 3.2 对比表

| 维度 | PostgreSQL 16 | MySQL 8.x | 结论 |
| --- | --- | --- | --- |
| UUID 主键 | 原生 `uuid`（16 字节），`gen_random_uuid()` 内建 | `BINARY(16)` 或 `CHAR(36)` | PG 优 |
| 时间类型 | `TIMESTAMPTZ` 原生时区语义 | `TIMESTAMP` 受会话参数影响 | PG 明显优 |
| JSON 存储 | `jsonb` + GIN + 路径查询 | `JSON` 索引表达力弱 | PG 优 |
| 部分索引 / 表达式索引 | 完整支持 `WHERE deleted_at IS NULL` | 不支持部分索引 | PG 显著优 |
| 软删除唯一约束 | 部分唯一索引一行解决 | 需生成列 trick | PG 优 |
| 并发写入 | MVCC + `FOR UPDATE`/`ON CONFLICT` 稳定 | 间隙锁，死锁模式不同 | PG 略优 |
| Upsert | `ON CONFLICT ... DO UPDATE RETURNING` | `ON DUPLICATE KEY UPDATE`（无 RETURNING） | PG 优 |
| 序列与游标 | `BIGSERIAL` / `IDENTITY` | `AUTO_INCREMENT` | 平 |
| SQLAlchemy 支持 | 一等公民 | 良好 | 平 |
| Alembic 迁移 | 部分索引/表达式索引可完整表达 | 部分特性无法表达 | PG 优 |
| 运维复杂度 | 单容器；`pg_dump` | 单容器；`mysqldump` | 平 |
| 许可 | PostgreSQL License（类 MIT/BSD） | GPLv2 | PG 略优 |

### 3.3 关键差异（针对本项目）

1. **软删除唯一约束是硬需求**：账户名、分类名在用户域内唯一，删除后可重建同名。PG 一行部分唯一索引解决。
2. **冲突记录需要 JSONB**：`sync_conflicts.local_payload`/`server_payload` 为半结构化数据，GIN 索引与 `@>` 便于排查。
3. **时区行为确定性**：`TIMESTAMPTZ` 避免会话语义隐性错误；配合本地日期锚点（D-05）保证账务日期不漂移。
4. **幂等写入**：`ON CONFLICT DO NOTHING RETURNING` 让"重复请求返回首次结果"只需一条 SQL。

### 3.4 结论

**主数据库采用 PostgreSQL 16**（`postgres:16-alpine`）。理由优先级：部分索引（软删除）> JSONB（冲突记录）> TIMESTAMPTZ（时区确定性）> ON CONFLICT 语义。

**部署前验证要求（D-01 强制）**：PHASE-18 部署前必须验证并记录：
1. PostgreSQL 16 支持周期（EOL 时间）与升级路径；
2. 目标宿主机上的兼容性（容器运行时、卷权限、locale/排序规则）；
3. 运维成本（备份耗时、`pg_dump` 体积、监控项、故障恢复演练）。

**反向选择条件**（若出现以下情况需重开本 ADR）：部署环境仅支持 MySQL；PG 在目标 VPS 资源不可接受（> 512MB 常驻且无法调优）；支持周期无法覆盖项目预期生命周期。

## 4. 决策

| 项 | 决策 | 状态 |
| --- | --- | --- |
| 主数据库 | PostgreSQL 16 | **Accepted**（D-01） |
| 客户端本地库 | SQLite（`package:sqlite3` + `drift/native`；Drift ≥ 2.32 无需 `sqlite3_flutter_libs`） | Accepted |
| 金额类型 | `BIGINT`（`*_minor`） | Accepted |
| ID 类型 | UUIDv7 字符串（API）/ `text`/`uuid`（PG）/ `TEXT`（SQLite） | Accepted |
| 时间类型 | PG `TIMESTAMPTZ` + 本地日期锚点 `date`；SQLite `INTEGER`（UTC ms）+ `TEXT`（`YYYY-MM-DD`） | Accepted |
| 账务实现 | **规则文档单一 + Dart/Python 双实现 + 共享夹具**（D-04） | Accepted |
| 时区库 | `timezone` + `flutter_timezone` | Accepted（版本待 PHASE-06） |
| 字符集/排序 | UTF8；排序待 PHASE-03 定 | 待 PHASE-03 |

## 5. 后果

**正面**

- 软删除唯一约束、冲突记录、增量游标全部有原生支持。
- SQLAlchemy 一等支持，Alembic 能完整表达索引与约束。

**负面/成本**

- 运维需熟悉 PG。
- 镜像体积略大于 MySQL。
- 双端实现账务规则需共享夹具维护，增加测试维护成本（但换来跨端一致性可验证）。

## 6. 实施约束（写入 DATABASE / PHASE-03 验收）

1. 所有唯一约束为"部分唯一索引 + `WHERE deleted_at IS NULL`"。
2. 冲突记录使用 `jsonb` + GIN。
3. 所有时间字段 `TIMESTAMPTZ`；业务另存本地日期锚点。
4. 所有金额 `BIGINT`，禁止 `NUMERIC` 做业务运算。
5. 迁移禁止 `DROP COLUMN`（先加后迁）。
6. 迁移目录唯一为 `backend/alembic/versions/`。

## 7. 参考

- Drift 官方 Native Drift：https://drift.simonbinder.eu/platforms/vm/
- SQLite JSONB：https://sqlite.org/jsonb.html
- SQLite `VACUUM INTO`：https://sqlite.org/lang_vacuum.html
- PostgreSQL 部分索引与 JSONB 官方文档

## 8. 变更记录

| 版本 | 日期 | 变更 |
| --- | --- | --- |
| v1.0 | 2026-12-08 | 初版（Proposed） |
| **v1.1** | 2026-12-08 | 状态 → **Accepted**（D-01）；补充部署前验证要求；补充 D-04/D-05/D-08/D-09 决策；迁移目录统一为 `backend/alembic/` |