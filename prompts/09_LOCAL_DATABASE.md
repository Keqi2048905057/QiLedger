# PHASE-09 本地数据库

| 字段 | 内容 |
| --- | --- |
| 阶段编号 | PHASE-09 |
| 阶段名称 | 本地数据库（Drift Schema、DAO、Repository、Outbox） |
| 阶段类型 | 代码 |
| 前置依赖 | PHASE-03、PHASE-06、PHASE-08 COMPLETED |

---

## 1. 阶段目标

1. 按冻结 Schema 实现本地 SQLite（Drift）数据库：表、索引、迁移、DAO。
2. 实现 Repository（domain 接口的实现）与 UoW（业务写入 + Outbox 同事务）。
3. 为 PHASE-10/11/12 提供可用的本地持久化能力，为 PHASE-15 提供 Outbox 基础。

## 2. 前置依赖

- PHASE-03 `COMPLETED`（Schema 冻结）。
- PHASE-06 `COMPLETED`（脚手架 + ledger_data 包）。
- PHASE-08 `COMPLETED`（domain 实体与接口定义）。

## 3. 必读文档

- `docs/DATABASE.md` §1 通用约定、§4 客户端表结构（4.1-4.4）。
- `docs/SYNC_PROTOCOL.md` §3 Outbox 设计（O-01..O-06）。
- `docs/ARCHITECTURE.md` §5 数据层。
- `docs/TEST_PLAN.md` §5 本地数据库测试。
- `docs/OPEN_QUESTIONS.md` Q-02（codegen）、Q-04（加密）。

## 4. 详细执行任务

| 序号 | 任务 | 要点 |
| --- | --- | --- |
| T-09-1 | 配置 `drift` + `drift_dev` + `build_runner`，生成代码 | Q-02 结论 |
| T-09-2 | 定义 5 张业务表（accounts/categories/transactions/transfers/budgets）+ 4 张本地表（outbox/sync_state/conflicts/app_settings） | 与 DATABASE §4 一致 |
| T-09-3 | 实现索引（部分唯一索引、日期索引、outbox 待发送索引） | SQLite 部分索引语法验证 |
| T-09-4 | 实现外键与 `PRAGMA foreign_keys = ON` | 迁移时注意 |
| T-09-5 | 实现 `MigrationStrategy`（初始 v1，预留 v2 示例与测试） | schema 快照 |
| T-09-6 | 实现数据库打开方式：`NativeDatabase.createInBackground` + WAL | 参考 Drift 官方文档 |
| T-09-7 | 实现各表 DAO：CRUD、软删除过滤、分页查询、聚合查询 | 查询必须有索引 |
| T-09-8 | 实现 `AccountRepository` / `CategoryRepository` / `TransactionRepository` / `TransferRepository` / `BudgetRepository` | 实现 domain 接口 |
| T-09-9 | 实现 `UnitOfWork`：`runInTransaction(businessWrite, outboxOps)` | O-01 原子性 |
| T-09-10 | 实现 `OutboxDao`（enqueue/dequeue/markRetry/listPending）与退避字段 | SYNC §3.2 |
| T-09-11 | 实现余额聚合 SQL（Drift custom query），与 domain 计算结果比对 | 一致性测试 |
| T-09-12 | 实现 `KeyProvider` 接口占位（SQLCipher 预留） | Q-04 |
| T-09-13 | 编写 DAO 与集成测试（内存 SQLite） | TEST_PLAN §5 |
| T-09-14 | 编写迁移测试（drift_dev migration test） | v1 -> v2 |
| T-09-15 | 实现 10 万条数据性能测试（余额聚合 < 300ms） | |

## 5. 允许修改范围

- `client/packages/ledger_data/**`、`client/packages/ledger_domain/lib/src/repositories/`（接口）。
- `client/apps/ledger_app/lib/data/**`（数据库实例装配，不涉及 UI 业务）。
- `client/packages/ledger_data/test/**`。

## 6. 禁止修改范围

- 不得实现 UI 页面或业务交互（PHASE-10/11）。
- 不得实现网络同步逻辑（PHASE-15），仅准备 Outbox 与表结构。
- 不得修改 frozen Schema（如需变更走 PHASE-03 修订）。
- 不得在 DAO 中写账务计算（必须调用 domain）。

## 7. 技术约束

1. 时间列全部 INTEGER（UTC 毫秒）。
2. 金额列全部 INTEGER（分）。
3. 业务写入 + Outbox 入队必须同事务。
4. 所有查询必须参数化（Drift 类型安全 API）。
5. WAL 模式开启；数据库在后台 isolate 打开。
6. schemaVersion 变更必须保留 schema 快照文件。
7. 禁止在 UI isolate 上执行重查询。

## 8. 预期交付文件

```
client/packages/ledger_data/lib/
  ledger_data.dart
  src/db/database.dart              # @DriftDatabase
  src/db/tables/*.dart
  src/db/daos/*.dart
  src/repository/*_repository_impl.dart
  src/uow/unit_of_work.dart
  src/outbox/outbox_dao.dart
  src/db/migration/schema_v1.json
client/packages/ledger_data/test/
  dao_test.dart  repository_test.dart  outbox_atomicity_test.dart
  migration_test.dart  balance_query_test.dart  performance_test.dart
```

## 9. 验收标准

1. `flutter test`（或 `dart test`）全绿；DAO/Repository 测试覆盖每条查询。
2. Outbox 原子性：模拟在业务写入后抛错，验证 outbox 无残留。
3. 部分唯一索引生效：软删除后同名可重建；未删除时同名被拒。
4. 余额聚合 SQL 与 domain 计算在 100 组随机数据上完全一致。
5. 迁移测试 v1 -> v2 通过（含数据保留）。
6. 10 万条交易下余额聚合 < 300ms。
7. WAL 模式已开启（`PRAGMA journal_mode` 返回 wal）。
8. 断电模拟（强制关闭后重开）不丢失已提交事务。

## 10. 测试要求

```bash
cd client/packages/ledger_data
flutter test
flutter test --coverage
# 性能
flutter test test/performance_test.dart --dart-define=PERF=1
```

附输出摘要与覆盖率。

## 11. 人工确认事项

1. 是否启用 drift codegen（Q-02）。
2. SQLCipher 接入时机（Q-04）。
3. 单库单用户确认。

## 12. 失败处理要求

- 若 SQLite 不支持某索引（如表达式索引）：采用"生成列 + 复合唯一"或应用层校验，记录差异并更新 DATABASE。
- 若性能不达标：先加索引、再优化 SQL；不得通过缓存掩盖问题。

## 13. 阶段完成条件

1. 第 9 节全部满足。
2. 性能与一致性测试报告已附。
3. PHASE_STATUS 更新。

## 14. 下一阶段交接要求

- 交接单需提供：表与 DAO 清单、Repository 方法清单、Outbox API、迁移策略、性能数据。
- PHASE-10/11/12 通过 Repository 访问数据；PHASE-15 通过 Outbox + SyncEngine 访问。