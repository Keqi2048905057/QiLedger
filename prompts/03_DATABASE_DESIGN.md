# PHASE-03 数据库设计

| 字段 | 内容 |
| --- | --- |
| 阶段编号 | PHASE-03 |
| 阶段名称 | 数据库设计（云端 PostgreSQL + 客户端 SQLite） |
| 阶段类型 | 文档 |
| 前置依赖 | PHASE-02 COMPLETED；ADR-001 主数据库已决 |

---

## 1. 阶段目标

1. 把 `docs/DATABASE.md` 与 `docs/ER_DIAGRAM.md` 评审为可施工的**冻结基线**。
2. 明确所有表、字段、类型、约束、索引、软删除、迁移策略。
3. 明确客户端 SQLite 与服务端 PostgreSQL 的映射差异，保证"逻辑同构、物理适配"。

## 2. 前置依赖

- PHASE-02 `COMPLETED`（架构与依赖规则已定）。
- `docs/decisions/ADR-001-TECH-STACK.md` 状态为 Accepted（否则阻塞）。

## 3. 必读文档

| 文档 | 关注章节 |
| --- | --- |
| docs/DATABASE.md | 全文 |
| docs/ER_DIAGRAM.md | 全文 |
| docs/ACCOUNTING_RULES.md | §1 不变量、§6 余额计算（影响索引与聚合） |
| docs/SYNC_PROTOCOL.md | §3-§9（change_log、idempotency、conflicts 字段） |
| docs/ARCHITECTURE.md | §5 数据层、§6 依赖矩阵 |
| docs/PRD.md | FR-01 ~ FR-11（字段来源） |

## 4. 详细执行任务

| 序号 | 任务 | 要点 |
| --- | --- | --- |
| T-03-1 | 逐表复核字段：类型、是否可空、默认值、CHECK | 6 张业务表 + 6 张系统表 |
| T-03-2 | 复核索引：每个列表/聚合查询必须有索引覆盖 | 在表下写明"服务于哪个查询" |
| T-03-3 | 复核软删除唯一约束（PG 部分索引 / SQLite 部分索引）并注明写法差异 | 分类的 COALESCE/IFNULL 表达式索引重点验证 |
| T-03-4 | 明确外键策略：哪些 FK 禁止级联删除（全部禁止物理删除） | 引 ACCOUNTING_RULES §10 |
| T-03-5 | 明确金额与时间字段的物理类型（PG BIGINT/TIMESTAMPTZ；SQLite INTEGER） | 两端映射表 |
| T-03-6 | 设计 Alembic 迁移目录与命名规范，写明 rev 序列规划 | backend/alembic 说明 |
| T-03-7 | 设计 Drift schemaVersion 策略与迁移测试方式（schema 快照） | client 说明 |
| T-03-8 | 设计数据保留与清理策略（软删除 180 天、change_log 90 天等） | DATABASE §6 |
| T-03-9 | 给出余额聚合、本月统计、预算进度的参考 SQL（PG 与 SQLite 双版本） | DATABASE §5 扩展 |
| T-03-10 | 关闭 Q-09（余额缓存列）、确定客户端单库单用户策略 | OPEN_QUESTIONS 更新 |
| T-03-11 | 更新 ER_DIAGRAM 使其与 DATABASE 完全一致（含字段清单） | ER_DIAGRAM |
| T-03-12 | 输出"Schema 评审清单"供 PHASE-09/13 对照实现 | DATABASE 附录 |

## 5. 允许修改范围

- `docs/DATABASE.md`、`docs/ER_DIAGRAM.md`、`docs/OPEN_QUESTIONS.md`、`docs/GLOSSARY.md`（新增术语）。
- `management/*`。

## 6. 禁止修改范围

- 不得创建实际数据库、迁移脚本或 ORM 模型代码（PHASE-13 才落地）。
- 不得修改 `docs/API_SPEC.md`（PHASE-04 负责）。
- 不得修改账务规则（如发现规则与结构冲突，登记而非直接改）。

## 7. 技术约束

1. 所有金额 `BIGINT`/`INTEGER`（分）；时间 UTC。
2. 所有主键为 UUID 字符串（UUIDv7）。
3. 业务数据禁止物理删除；唯一约束必须兼容软删除。
4. 所有写路径必须能写入 `change_log`（服务端）与 `outbox`（客户端）。
5. 迁移必须可 downgrade；禁止删除列（先弃用）。
6. 索引必须对应具体查询，禁止"预防性加索引"。

## 8. 预期交付文件

- `docs/DATABASE.md`（v1.1 冻结基线，含评审清单与双端 SQL）
- `docs/ER_DIAGRAM.md`（v1.1，字段级）
- `docs/OPEN_QUESTIONS.md`（Q-09 关闭，Q-01 状态确认）
- `management/PHASE_STATUS.md`、`management/CHANGELOG.md`

## 9. 验收标准

1. 每张表都有：字段表（类型/约束/说明）、索引表（含用途）、约束与校验规则。
2. 客户端与服务端字段映射表完整，无遗漏字段。
3. 余额聚合、统计、预算三类查询都有 PG/SQLite 双版本 SQL。
4. 软删除唯一约束的两种写法均在文档中给出，并注明 SQLite 验证方法。
5. ER 图与表的字段一致（脚本或人工逐项核对）。
6. 迁移策略包含：初始迁移、变更流程、downgrade、数据回填规则。
7. Q-09 关闭；Q-01 状态为已决。

## 10. 测试要求

文档阶段：

| 检查 | 方法 |
| --- | --- |
| 字段名一致性 | 脚本提取 DATABASE 字段与 ER 图字段比对 |
| 金额字段命名 | 所有金额列必须以 `_minor` 结尾 |
| 时间字段命名 | 所有时间列必须以 `_at` 结尾或为 `date` 类型 |
| 索引覆盖 | 人工核对每个查询对应索引 |
| SQL 可执行性 | 在本地临时 PG 容器与 SQLite 中试跑 `EXPLAIN` |

> 若本机无 Docker（T-02），SQLite 部分可用 `sqlite3` CLI 验证；PG 部分记录为 BLOCKED 并在 PHASE-13 补验证。

## 11. 人工确认事项

1. Schema 冻结确认（冻结后变更需 ADR）。
2. Q-09 结论。
3. 是否同意"客户端单库单用户"。

## 12. 失败处理要求

- 若 SQLite 不支持某索引表达式：改用等价方案（复合唯一 + 触发器或应用层校验），并在文档记录差异。
- 若发现字段缺失导致 PRD 需求无法满足：登记 OPEN_QUESTIONS 并回退 PHASE-01/02 修订。

## 13. 阶段完成条件

1. 第 9 节验收标准全部满足。
2. 冻结标记写入 DATABASE.md 顶部（状态：Frozen v1.1）。
3. 人工签字确认。
4. PHASE_STATUS 更新。

## 14. 下一阶段交接要求

- 交接单需提供：表清单、字段清单（供 PHASE-04 API 字段命名）、索引清单（供 PHASE-09/13 实现核对）。
- PHASE-04 与 PHASE-09/13 必须以本阶段冻结的 Schema 为准。