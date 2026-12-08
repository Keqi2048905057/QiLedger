# PHASE-02 系统架构设计

| 字段 | 内容 |
| --- | --- |
| 阶段编号 | PHASE-02 |
| 阶段名称 | 系统架构设计与评审 |
| 阶段类型 | 文档 |
| 前置依赖 | PHASE-01 COMPLETED（PRD 已冻结） |
| 当前状态 | NOT_STARTED |

---

## 0. 开卷确认（AGENTS.md §0 强制）

| # | 动作 | 完成 |
| --- | --- | --- |
| 1 | 完整阅读 `AGENTS.md` | [ ] |
| 2 | 阅读 `management/PHASE_STATUS.md`（确认 PHASE-01 为 COMPLETED） | [ ] |
| 3 | 阅读 `management/PHASE_DEPENDENCIES.md` | [ ] |
| 4 | 阅读本提示词 §3 全部"必读文档" | [ ] |
| 5 | 阅读 `docs/ARCHITECTURE.md` §6 依赖矩阵 | [ ] |
| 6 | 填写 `management/HANDOFF_TEMPLATE.md` 第 0 节 | [ ] |

## 1. 阶段目标

1. 把 `docs/ARCHITECTURE.md` 从初稿评审为可施工的架构基线。
2. 固化模块边界、依赖方向、数据流、部署拓扑、测试目录与命令。
3. 完成 ADR-001 评审（技术栈冻结 + 主数据库选型），**状态须为 Accepted**。

## 2. 前置依赖

- PHASE-01 `COMPLETED`（PRD 冻结，需求编号可用）。
- PHASE-00 文档基线被批准。

## 3. 必读文档

| 文档 | 关注章节 |
| --- | --- |
| `AGENTS.md` | 全文 |
| `management/PHASE_STATUS.md` / `management/PHASE_DEPENDENCIES.md` / `management/DECISION_LOG.md` | 全文 |
| `docs/PRD.md` | 全文（需求 → 模块映射） |
| `docs/PROJECT_PLAN.md` | §9 技术栈、§10 总体架构、§16 测试策略 |
| `docs/ARCHITECTURE.md` | 全文 |
| `docs/decisions/ADR-001-TECH-STACK.md` | 全文 |
| `docs/DATABASE.md` | §1（为 PHASE-03 预留输入） |
| `docs/SYNC_PROTOCOL.md` | §2（双版本计数器） |
| `docs/TEST_PLAN.md` | §1 层级、§12 命令 |

## 4. 详细执行任务

| 序号 | 任务 | 产出位置 |
| --- | --- | --- |
| T-02-1 | 建立"需求 → 模块"追踪矩阵（FR 编号 × 客户端模块 / 后端模块） | ARCHITECTURE 新增 §11 |
| T-02-2 | 细化 Flutter **pub workspace** 结构（`client/pubspec.yaml` 根 + apps + packages），列出各包公开 API 草案 | ARCHITECTURE §3.1 |
| T-02-3 | 细化后端目录与路由分组，明确 service 与 repository 边界 | ARCHITECTURE §4 |
| T-02-4 | 明确依赖矩阵与 **CI 检查方案**（`scripts/check_deps.py` + `.github/workflows/ci.yml`） | ARCHITECTURE §6 |
| T-02-5 | 明确 Riverpod provider 分层与 GoRouter 守卫方案（含设备管理路由 `/settings/devices`） | ARCHITECTURE §3.4/§3.5 |
| T-02-6 | 定义错误处理模型（客户端异常类型 + 服务端错误码映射，覆盖 API_SPEC §1.3 全部错误码） | ARCHITECTURE 新增 §12 |
| T-02-7 | 定义日志与可观测性（request_id、脱敏规则） | ARCHITECTURE 新增 §13 |
| T-02-8 | **固化测试目录与命令**：Dart 在包内 `test/`，Python 在 `backend/tests`、`tests/contract`、`tests/e2e` | ARCHITECTURE §3.3、TEST_PLAN §12 |
| T-02-9 | 评审 ADR-001：核对比较维度、结论、反向选择条件、部署前验证要求；状态置 Accepted | ADR-001 |
| T-02-10 | 输出"技术栈变更清单"（与初始选型差异逐条说明） | ARCHITECTURE 新增 §14 |
| T-02-11 | 评审扩展点（多币种/家庭共享/实时同步/加密/自托管）是否被当前设计阻断 | ARCHITECTURE §8 |
| T-02-12 | 落实 **D-04**：明确"规则文档单一 + 双端实现 + 共享夹具"的目录（`tests/fixtures/accounting/`）与一致性检查方式 | ARCHITECTURE §4.3、ACCOUNTING_RULES §12 |
| T-02-13 | 落实 **D-09**：依赖清单加入 `timezone`、`flutter_timezone`，并登记审批 | ARCHITECTURE、PROJECT_PLAN §9.1 |
| T-02-14 | 更新台账 | `management/*` |

## 5. 允许修改范围

- `docs/ARCHITECTURE.md`、`docs/decisions/ADR-001-TECH-STACK.md`、`docs/OPEN_QUESTIONS.md`、`docs/PROJECT_PLAN.md` §9/§10。
- `management/*`。

## 6. 禁止修改范围

- 不得修改 `docs/PRD.md` 的冻结需求（变更走 PRD 修订流程并登记）。
- 不得编写任何代码或工程配置文件。
- 不得直接下结论修改技术栈（必须走 ADR）。
- 不得引入 ARCHITECTURE §8 之外的新基础设施（消息队列、服务网格等）。

## 7. 技术约束

1. 依赖方向单向：presentation → application → domain；data 实现 domain 接口。
2. 账务规则**来源**唯一（文档）；实现为 Dart + Python 两套，以共享夹具保证一致。
3. 跨端一致性只能通过 HTTP API。
4. 新增组件必须能回答"不引入它会怎样"。
5. 架构文档中的每个模块必须对应到 FR 编号（无孤儿模块）。

## 8. 预期交付文件

- `docs/ARCHITECTURE.md`（v1.2，含追踪矩阵、错误模型、可观测性、测试目录与命令、变更清单）
- `docs/decisions/ADR-001-TECH-STACK.md`（状态 Accepted）
- `docs/OPEN_QUESTIONS.md`（Q-01/Q-09 已决；新增态确认）
- `management/PHASE_STATUS.md`、`management/CHANGELOG.md`、`management/HANDOFF_TEMPLATE.md`

## 9. 验收标准

1. 需求追踪矩阵覆盖 PRD 全部 `[必须]` 需求，无遗漏、无孤儿模块。
2. 依赖矩阵中每个"禁止依赖"都有自动化检查方案（脚本或 linter 规则）。
3. 错误模型包含：客户端异常类型表、服务端错误码映射表、用户可见文案规则。
4. ADR-001 状态为 Accepted，比较维度 ≥ 8 项，含反向选择条件与部署前验证要求。
5. 技术栈变更清单为空，或有逐条理由与影响分析。
6. 测试目录与命令**与真实仓库布局一致**（`client/packages/*/test`、`backend/tests`、`tests/contract`、`tests/e2e`）。
7. 扩展点评审结论明确：当前设计不阻断 P1/P2 关键能力。

## 10. 测试要求

| 检查 | 方法 |
| --- | --- |
| 追踪矩阵完整性 | 脚本比对 PRD 中 `FR-\d\d-\d` 清单与矩阵第一列 |
| 依赖规则可执行 | 人工审查每行是否有落地手段 |
| 交叉引用有效性 | `scripts/check_consistency.ps1` 的引用检查 |
| 测试命令可解析 | 逐条命令核对目标目录存在 |
| ADR 结构完整 | 背景/选项/比较/决策/后果/约束齐全 |

## 11. 人工确认事项

1. ADR-001 是否批准（PostgreSQL 16）。
2. 是否同意 `dependency_guard` 的检查方式（Python 脚本）。
3. 是否同意 Redis 推迟到 P1。
4. `timezone` / `flutter_timezone` / `flutter_secure_storage` 等"待审批"依赖是否批准（PHASE-06 正式引入）。

## 12. 失败处理要求

- 若 ADR 未获批准：相关假设标注"待定"，PHASE-03 阻塞，状态置 `BLOCKED`。
- 若发现 PRD 需求无法落到模块：登记 OPEN_QUESTIONS 并回退 PHASE-01 修订，不得强行塞入现有模块。
- 若测试目录与真实布局不符：必须修正文档而非改布局（布局由本阶段定义）。

## 13. 阶段完成条件

1. §9 验收标准全部满足。
2. ADR-001 状态为 Accepted（并记录审批人与日期）。
3. 人工确认架构基线。
4. PHASE_STATUS 更新，测试检查已运行。

## 14. 下一阶段交接要求

- 交接单需给出：模块清单、依赖规则、数据库选型结论（供 PHASE-03）、API 设计输入（供 PHASE-04）、依赖审批结论（供 PHASE-06）。
- PHASE-03/04/05 可并行启动（均只依赖 02）。
