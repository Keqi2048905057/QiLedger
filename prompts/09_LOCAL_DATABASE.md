# PHASE-09 本地数据库

| 字段 | 内容 |
| --- | --- |
| 阶段编号 | PHASE-09 |
| 阶段名称 | 本地数据库（Drift Schema、DAO、Repository、Outbox、加密可行性验证） |
| 阶段类型 | 代码 |
| 前置依赖 | PHASE-03、PHASE-06、PHASE-07、PHASE-08 COMPLETED |
| 当前状态 | NOT_STARTED |

---

## 0. 开卷确认（AGENTS.md §0 强制）

| # | 动作 | 完成 |
| --- | --- | --- |
| 1 | 完整阅读 `AGENTS.md` | [ ] |
| 2 | 阅读 `management/PHASE_STATUS.md`（确认 03、06、07、08 为 COMPLETED） | [ ] |
| 3 | 阅读 `management/PHASE_DEPENDENCIES.md` | [ ] |
| 4 | 阅读本提示词 §3 全部"必读文档" | [ ] |
| 5 | 阅读 `docs/ARCHITECTURE.md` §6 依赖矩阵 | [ ] |
| 6 | 填写 `management/HANDOFF_TEMPLATE.md` 第 0 节 | [ ] |

## 1. 阶段目标

1. 按冻结 Schema 实现本地 SQLite（Drift）数据库：表、索引、迁移、DAO（**字段级 DDL 见 DATABASE §4**）。
2. 实现 Repository（domain 接口实现）与 UoW（业务写入 + Outbox 同事务），**版本双轨**（`local_revision` / `sync_base_version` / `version`）。
3. 为 PHASE-10/11/12 提供持久化能力，为 PHASE-15 提供 Outbox 基础。
4. **完成 D-06 要求的加密可行性验证**（Android + Windows），并诚实记录结论。

## 2. 前置依赖

- PHASE-03 `COMPLETED`（Schema 冻结）。
- PHASE-06 `COMPLETED`（workspace 脚手架 + `ledger_data` 包）。
- **PHASE-07 `COMPLETED`**（`lib/platform/`、`layout/`、DI 组合根已建立，数据库装配需挂载其中）。
- PHASE-08 `COMPLETED`（domain 实体与接口定义 + 共享夹具）。

## 3. 必读文档

| 文档 | 关注章节 |
| --- | --- |
| `AGENTS.md` | §0、§6 数据库开发规范、§8 同步规范 |
| `management/PHASE_STATUS.md` / `management/PHASE_DEPENDENCIES.md` / `management/DECISION_LOG.md` | 全文（D-05 时间锚点、D-06 加密、DL-17 Windows 路径） |
| `docs/DATABASE.md` | §1 通用约定、**§4 客户端字段级 DDL（4.0–4.10）**、§7.2 备份配置、§7.3 分发迁移 |
| `docs/SYNC_PROTOCOL.md` | §2.1 双版本、§3 Outbox（含 `base_payload`/`restore_epoch`/`state`）、§8 匿名合并 |
| `docs/ARCHITECTURE.md` | §3.3 测试目录、§5 数据层 |
| `docs/TEST_PLAN.md` | §5 本地数据库测试、§12 命令 |
| `docs/SECURITY.md` | §5 本地安全（含 §5.1 加密真实边界） |
| `docs/OPEN_QUESTIONS.md` | Q-02、Q-04、Q-11 |

## 4. 详细执行任务

| 序号 | 任务 | 要点 |
| --- | --- | --- |
| T-09-1 | 配置 `drift` + `drift_dev` + `build_runner`，生成代码 | Q-02 结论 |
| T-09-2 | 定义 **5 张业务表**（accounts/categories/transactions/transfers/budgets）+ **4 张本地表**（outbox/sync_state/conflicts/app_settings） | 与 DATABASE §4 逐字段一致 |
| T-09-3 | 实现**版本双轨三列**：`version`（默认 0）、`sync_base_version`（默认 0）、`local_revision`（默认 1） | A-11 / SYNC V-01~V-05 |
| T-09-4 | 实现**时间锚点四字段**（`occurred_at`/`occurred_local_date`/`occurred_tz`/`occurred_offset_minutes`）与自洽校验 | D-05 |
| T-09-5 | 实现 `parent_key` / `category_key` 生成列（替代 `IFNULL(parent_id,'')` 表达式索引） | DATABASE §1.2 |
| T-09-6 | 实现索引（部分唯一索引、日期索引、outbox 待发送索引、冲突 open 唯一索引） | SQLite 语法实测 |
| T-09-7 | 实现外键与 `PRAGMA foreign_keys = ON` | 迁移时注意 |
| T-09-8 | 实现 `MigrationStrategy`（初始 v1 + 预留 v2 示例与测试） | `schema_vN.json` 快照 |
| T-09-9 | 实现数据库打开方式：`NativeDatabase.createInBackground` + WAL + `busy_timeout` | Drift 官方文档 |
| T-09-10 | 实现**平台路径**：Android `getApplicationSupportDirectory()`；Windows `%LOCALAPPDATA%\Ledger\data\` | DATABASE §4.10 |
| T-09-11 | 实现 **Windows 单实例写入约束**（命名互斥体 + `ledger.lock`） | DATABASE §4.10 |
| T-09-12 | 实现各表 DAO（CRUD、软删除过滤、分页、聚合） | 查询必须有索引 |
| T-09-13 | 实现 5 个 Repository（domain 接口实现） | — |
| T-09-14 | 实现 `UnitOfWork.runInTransaction(businessWrite, outboxOps)` | O-01 原子性 |
| T-09-15 | 实现 `OutboxDao`（enqueue/dequeue/markRetry/listPending/**折叠**） | SYNC §3.4 全条件 |
| T-09-16 | 实现余额聚合 SQL（Drift custom query），与 domain 结果比对 | 一致性测试 |
| T-09-17 | 实现 `KeyProvider` 接口占位 | Q-04 |
| T-09-18 | 实现 `app_settings` 的 `local_user_uuid` 初始化（UUIDv7） | FR-14-1 |
| T-09-19 | **D-06 加密可行性验证**：Android（sqlcipher_flutter_libs / SQLite3MultipleCiphers）与 Windows（原生 DLL）各做一次最小 PoC，记录结论与阻塞 | 必须写入交接单 |
| T-09-20 | 编写 DAO/Repository/Outbox 原子性/折叠/迁移/性能测试 | TEST_PLAN §5 |
| T-09-21 | 编写 10 万条数据性能测试（余额聚合 < 300ms） | — |
| T-09-22 | 更新台账 | `management/*` |

## 5. 允许修改范围

- `client/packages/ledger_data/**`、`client/packages/ledger_domain/lib/src/repositories/`（接口）。
- `client/apps/ledger_app/lib/data/**`（数据库装配，不涉及 UI 业务）。
- `client/apps/ledger_app/lib/platform/**`（路径与锁）。
- `management/*`、`writeups/phase-09/`。

## 6. 禁止修改范围

- 不得实现 UI 页面或业务交互（PHASE-10/11）。
- 不得实现网络同步逻辑（PHASE-15），仅准备 Outbox 与表结构。
- 不得修改 frozen Schema（如需变更走 PHASE-03 修订）。
- 不得在 DAO 中写账务计算（必须调用 domain）。
- 不得在未验证 Windows 原生依赖的情况下声称"跨平台加密已完成"（D-06）。

## 7. 技术约束

1. 时间列全部 `INTEGER`（UTC 毫秒）+ `TEXT`（`YYYY-MM-DD`）。
2. 金额列全部 `INTEGER`（最小单位）。
3. 业务写入 + Outbox 入队必须同事务。
4. 所有查询必须参数化（Drift 类型安全 API）。
5. WAL 开启；数据库在后台 isolate 打开。
6. `schemaVersion` 变更必须保留 schema 快照文件。
7. 禁止在 UI isolate 执行重查询。
8. 本地 `user_id` 永不为 NULL（匿名期 = `local_user_uuid`）。

## 8. 预期交付文件

```
client/packages/ledger_data/lib/
  ledger_data.dart
  src/db/database.dart              # @DriftDatabase
  src/db/tables/*.dart
  src/db/daos/*.dart
  src/db/migration/{migration_strategy.dart,schema_v1.json}
  src/repository/*_repository_impl.dart
  src/uow/unit_of_work.dart
  src/outbox/{outbox_dao,outbox_coalescer}.dart
  src/security/key_provider.dart
client/packages/ledger_data/test/
  dao_test.dart  repository_test.dart  outbox_atomicity_test.dart  outbox_coalesce_test.dart
  version_semantics_test.dart  migration_test.dart  balance_query_test.dart  performance_test.dart
  platform_path_test.dart  single_instance_test.dart
client/apps/ledger_app/lib/data/db_wiring.dart
client/apps/ledger_app/lib/platform/windows/{instance_lock,db_path}.dart
writeups/phase-09/encryption_feasibility.md   # D-06 验证结论
```

## 9. 验收标准

1. `flutter test`（`ledger_data`）全绿；DAO/Repository 测试覆盖每条查询。
2. **版本语义**：本地编辑只增 `local_revision`，`version`/`sync_base_version` 不变（专项测试）。
3. **时间锚点**：四字段写入自洽；改时区后历史记录 `occurred_local_date` 不变（专项测试）。
4. **Outbox 原子性**：业务写入后抛错，outbox 无残留。
5. **Outbox 折叠**：删除→恢复不被折叠；`base_version`/`base_payload` 继承最早基线；`restore_epoch` 生效。
6. 部分唯一索引生效：软删除后同名可重建；未删除时同名被拒。
7. 余额聚合 SQL 与 domain 在 100 组随机数据上完全一致。
8. 迁移测试 v1 → v2 通过（含数据保留）。
9. 10 万条交易下余额聚合 < 300ms；`PRAGMA journal_mode` 返回 `wal`。
10. Windows 数据库路径为 `%LOCALAPPDATA%\Ledger\data\`；第二进程被拒绝。
11. **加密可行性验证报告存在**，结论明确（通过 / 阻塞 + 原因），且文档未夸大。
12. Android `allowBackup=false` 已配置。

## 10. 测试要求

```bash
cd client/packages/ledger_data && flutter test
cd client/packages/ledger_data && flutter test --coverage
cd client/packages/ledger_data && flutter test test/performance_test.dart --dart-define=PERF=1
cd client/apps/ledger_app    && flutter test
```

附输出摘要与覆盖率。

## 11. 人工确认事项

1. drift codegen 已启用（Q-02 已决）。
2. **SQLCipher 接入时机与 Windows 可行性结论**（Q-04 / D-06）。
3. 单库单用户确认；Q-11 单设备多账号策略。
4. 折叠规则（O-10/O-11）是否接受。

## 12. 失败处理要求

- 若 SQLite 不支持某索引：采用"生成列 + 复合唯一"，记录差异并更新 DATABASE §1.2。
- 若性能不达标：先加索引、再优化 SQL；不得通过缓存掩盖。
- 若 Windows 加密 PoC 失败：**明确标记 `BLOCKED`** 并记录原因；MVP 走"不加密 + 风险声明"，**不得**声称已完成。
- 若本机无 Flutter SDK：整阶段 `BLOCKED`，不得伪造测试通过。

## 13. 阶段完成条件

1. §9 全部满足。
2. 性能、一致性、加密可行性三份报告已附。
3. 测试命令已实际运行，输出入交接单。
4. PHASE_STATUS 更新。

## 14. 下一阶段交接要求

- 交接单需提供：表与 DAO 清单、Repository 方法清单、Outbox API 与折叠规则、迁移策略、性能数据、**加密可行性结论**。
- PHASE-10/11/12 通过 Repository 访问数据；PHASE-15 通过 Outbox + SyncEngine 访问。
