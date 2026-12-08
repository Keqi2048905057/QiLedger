# PHASE-03 数据库设计

| 字段 | 内容 |
| --- | --- |
| 阶段编号 | PHASE-03 |
| 阶段名称 | 数据库设计（PostgreSQL 16 + 客户端 SQLite） |
| 阶段类型 | 文档 |
| 前置依赖 | PHASE-02 COMPLETED |
| 当前状态 | NOT_STARTED |

---

## 0. 开卷确认（AGENTS.md §0 强制）

| # | 动作 | 完成 |
| --- | --- | --- |
| 1 | 完整阅读 `AGENTS.md` | [ ] |
| 2 | 阅读 `management/PHASE_STATUS.md`（确认 PHASE-02 为 COMPLETED） | [ ] |
| 3 | 阅读 `management/PHASE_DEPENDENCIES.md` | [ ] |
| 4 | 阅读本提示词 §3 全部"必读文档" | [ ] |
| 5 | 阅读 `docs/ARCHITECTURE.md` §6 依赖矩阵 | [ ] |
| 6 | 填写 `management/HANDOFF_TEMPLATE.md` 第 0 节 | [ ] |

## 1. 阶段目标

1. 把 `docs/DATABASE.md` 与 `docs/ER_DIAGRAM.md` 评审为可施工的**冻结基线**。
2. 明确所有表、字段、类型、约束、索引、软删除、迁移策略。
3. 明确客户端 SQLite 与服务端 PostgreSQL 的映射差异，保证"逻辑同构、物理适配"。

## 2. 前置依赖

- PHASE-02 `COMPLETED`（架构与依赖规则已定）。
- `docs/decisions/ADR-001-TECH-STACK.md` 状态为 **Accepted**（否则阻塞）。

## 3. 必读文档

| 文档 | 关注章节 |
| --- | --- |
| `AGENTS.md` | §0、§6 数据库开发规范 |
| `management/PHASE_STATUS.md` / `management/PHASE_DEPENDENCIES.md` / `management/DECISION_LOG.md` | 全文（D-01、D-05、D-06） |
| `docs/DATABASE.md` | 全文（§3 服务端、§4 客户端字段级 DDL、§7 平台约束） |
| `docs/ER_DIAGRAM.md` | 全文（§4 字段级核对清单） |
| `docs/ACCOUNTING_RULES.md` | §0 不变量、§6 余额计算、§9 时间与周期 |
| `docs/SYNC_PROTOCOL.md` | §2 双版本、§3 Outbox、§6 冲突、§8 匿名合并 |
| `docs/ARCHITECTURE.md` | §4 数据层、§6 依赖矩阵 |
| `docs/PRD.md` | FR-01 ~ FR-14（字段来源） |
| `docs/TOOL` 无 | — |

## 4. 详细执行任务

| 序号 | 任务 | 要点 |
| --- | --- | --- |
| T-03-1 | 逐表复核字段：类型、可空、默认值、`CHECK` | 服务端 8 业务表 + 4 支撑表；客户端 5 业务表 + 4 状态表 |
| T-03-2 | 复核索引：每个列表/聚合查询必须有索引覆盖，写明"服务于哪个查询" | 见 DATABASE 各表索引段 |
| T-03-3 | 复核软删除唯一约束（PG 部分索引 / SQLite 表达式或生成列） | 分类 `COALESCE(parent_id,'')` 与客户端 `parent_key` 生成列 |
| T-03-4 | 明确外键策略：**循环外键**（`transactions.source_transfer_id` ↔ `transfers.fee_transaction_id`）的建表与 `ALTER ADD CONSTRAINT` 顺序 | DATABASE §3.7 |
| T-03-5 | 明确金额与时间的物理类型（PG `BIGINT`/`TIMESTAMPTZ`/`date`；SQLite `INTEGER`/`TEXT`） | 两端映射表 |
| T-03-6 | 核实服务端迁移目录**唯一**为 `backend/alembic/versions/`，`backend/migrations/` 不得存在 | AGENTS §5 |
| T-03-7 | 设计 Drift `schemaVersion` 策略与迁移测试方式（`schema_vN.json` 快照） | DATABASE §1.3 |
| T-03-8 | 设计数据保留与清理策略 | DATABASE §6 |
| T-03-9 | 给出余额聚合、月度统计、预算进度的 **PG 与 SQLite 双版本** SQL | DATABASE §5 |
| T-03-10 | 校验 `occurred_local_date` 三字段自洽规则与 `TIME_ANCHOR_MISMATCH` 错误码一致 | DATABASE §3.6、API_SPEC §1.5 |
| T-03-11 | 校验币种量纲：所有业务表含 `currency` + `currency_scale`，MVP 仅 `CNY/2` | DATABASE §3.4~§3.8 |
| T-03-12 | 校验手续费一致性约束（`fee_minor` ↔ 交易金额），确定是否加触发器（Q-16） | DATABASE §3.7 |
| T-03-13 | 关闭 Q-09（余额缓存列，保持派生）、Q-01 状态确认 | OPEN_QUESTIONS |
| T-03-14 | 更新 ER_DIAGRAM 使其与 DATABASE **逐字段**一致 | ER_DIAGRAM |
| T-03-15 | 输出"Schema 评审清单"供 PHASE-09/13 对照实现 | DATABASE 附录 |
| T-03-16 | 更新台账 | `management/*` |

## 5. 允许修改范围

- `docs/DATABASE.md`、`docs/ER_DIAGRAM.md`、`docs/OPEN_QUESTIONS.md`、`docs/GLOSSARY.md`（新增术语）。
- `docs/API_SPEC.md` 仅限"字段名/类型"与 DATABASE 对齐的修正（并在 CHANGELOG 记录）。
- `management/*`。

## 6. 禁止修改范围

- 不得创建实际数据库、迁移脚本或 ORM 模型代码（PHASE-13 才落地）。
- 不得修改账务规则语义（如发现规则与结构冲突，登记而非直接改）。
- 不得删除既有字段（只能追加弃用标记）。
- 不得新增 `backend/migrations/` 目录。

## 7. 技术约束

1. 所有金额 `BIGINT`/`INTEGER`（最小单位）；时间 UTC + 本地日期锚点。
2. 主键为 UUIDv7 字符串（API/PG 可为 `uuid`，SQLite `TEXT`）。
3. 业务数据禁止物理删除；唯一约束必须兼容软删除。
4. 所有写路径必须能写入 `change_log`（服务端）与 `outbox`（客户端）。
5. 迁移必须可 `downgrade`；禁止删除列（先弃用）。
6. 索引必须对应具体查询，禁止"预防性加索引"。
7. 客户端 `version` 默认 0（服务端版本镜像），`local_revision` 默认 1。

## 8. 预期交付文件

- `docs/DATABASE.md`（v2.1 冻结基线，含评审清单与双端 SQL）
- `docs/ER_DIAGRAM.md`（v2.1，字段级）
- `docs/OPEN_QUESTIONS.md`（Q-09 关闭；Q-16 结论）
- `management/PHASE_STATUS.md`、`management/CHANGELOG.md`、`management/HANDOFF_TEMPLATE.md`

## 9. 验收标准

1. 每张表都有：字段表（类型/约束/说明）、索引表（含用途）、约束与校验规则。
2. 客户端与服务端字段映射表完整，无遗漏字段（含 `local_revision`/`sync_base_version`/`server_updated_at`）。
3. 余额聚合、统计、预算三类查询都有 PG/SQLite 双版本 SQL。
4. 软删除唯一约束的两种写法均给出，并注明 SQLite 验证方法。
5. ER 图与表的字段一致（脚本或逐项核对，`ER_DIAGRAM.md` §4 清单全部打勾）。
6. 迁移策略包含：初始迁移、变更流程、`downgrade`、数据回填规则、循环外键顺序。
7. Q-09 关闭；Q-01 状态为已决；`backend/migrations/` 不存在。

## 10. 测试要求

| 检查 | 方法 |
| --- | --- |
| 字段名一致性 | 脚本提取 DATABASE 字段与 ER 图字段比对 |
| 金额字段命名 | 所有金额列以 `_minor` 结尾 |
| 时间字段命名 | 绝对时间 `_at`；本地日期 `_local_date`；时区 `_tz` |
| 索引覆盖 | 人工核对每个查询对应索引 |
| SQL 可执行性 | SQLite 部分用 `sqlite3` CLI 验证；PG 部分可用容器验证 |
| 目录唯一性 | `Test-Path backend/migrations` 必须为 `False` |

> 若本机无 Docker（T-02），PG 部分记录为 `BLOCKED` 并在 PHASE-13 补验证；**不得**声称已验证。

## 11. 人工确认事项

1. Schema 冻结确认（冻结后变更需 ADR）。
2. Q-09 结论（不加缓存列）。
3. 是否同意"客户端单库单用户"。
4. Q-16 手续费一致性是否加触发器。

## 12. 失败处理要求

- 若 SQLite 不支持某索引表达式：改用等价方案（生成列 + 复合唯一），并在文档记录差异。
- 若发现字段缺失导致 PRD 需求无法满足：登记 OPEN_QUESTIONS 并回退 PHASE-01/02 修订。
- 若无法在本机验证 PG：明确标记 `BLOCKED`，不得伪造通过。

## 13. 阶段完成条件

1. §9 验收标准全部满足。
2. 冻结标记写入 DATABASE 顶部（状态：`Frozen v2.1`）。
3. 人工签字确认。
4. PHASE_STATUS 更新，测试命令已运行。

## 14. 下一阶段交接要求

- 交接单需提供：表清单、字段清单（供 PHASE-04 API 命名）、索引清单（供 PHASE-09/13 核对）、循环外键与生成列说明。
- PHASE-04 与 PHASE-09/13 必须以本阶段冻结的 Schema 为准。
