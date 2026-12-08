# PHASE-02 系统架构设计

| 字段 | 内容 |
| --- | --- |
| 阶段编号 | PHASE-02 |
| 阶段名称 | 系统架构设计与评审 |
| 阶段类型 | 文档 |
| 前置依赖 | PHASE-01 COMPLETED（PRD 已冻结） |

---

## 1. 阶段目标

1. 把 `docs/ARCHITECTURE.md` 从初稿评审为可施工的架构基线。
2. 固化模块边界、依赖方向、数据流、部署拓扑。
3. 完成 ADR-001 评审（技术栈冻结 + 主数据库选型提交人工审批）。

## 2. 前置依赖

- PHASE-01 `COMPLETED`（PRD 冻结，需求编号可用）。
- PHASE-00 文档基线被批准。

## 3. 必读文档

| 文档 | 关注章节 |
| --- | --- |
| docs/PRD.md | 全部（需求→模块映射） |
| docs/ARCHITECTURE.md | 全部 |
| docs/PROJECT_PLAN.md | §9 技术栈、§10 总体架构、§16 测试策略 |
| docs/decisions/ADR-001-TECH-STACK.md | 全文 |
| AGENTS.md | §2 技术栈约束、§3 架构原则 |

## 4. 详细执行任务

| 序号 | 任务 | 产出位置 |
| --- | --- | --- |
| T-02-1 | 建立"需求 → 模块"追踪矩阵（FR 编号 × 客户端模块 / 后端模块） | ARCHITECTURE 新增 §11 |
| T-02-2 | 细化 Flutter 包结构：`apps/ledger_app` + `packages/{ledger_domain,ledger_data,ledger_ui}` 的公开 API 草案 | ARCHITECTURE §3 |
| T-02-3 | 细化后端目录与路由分组，明确 service 与 repository 边界 | ARCHITECTURE §4 |
| T-02-4 | 明确依赖矩阵与 CI 检查方案（如何自动禁止越界依赖） | ARCHITECTURE §6 |
| T-02-5 | 定义客户端状态流（Riverpod provider 分层）与路由守卫方案 | ARCHITECTURE §3.2/§3.3 |
| T-02-6 | 定义错误处理模型（客户端异常类型 + 服务端错误码映射） | ARCHITECTURE 新增 §12 |
| T-02-7 | 定义日志与可观测性方案（request_id、结构化日志、脱敏规则） | ARCHITECTURE 新增 §13 |
| T-02-8 | 评审 ADR-001：核对比较维度、结论、反向选择条件；提交人工审批 | ADR-001 更新状态 |
| T-02-9 | 输出"技术栈变更清单"（如与初始选型有差异，逐条说明） | ARCHITECTURE 新增 §14 |
| T-02-10 | 评审扩展点（多币种/家庭共享/实时同步/加密）是否会被当前设计阻断 | ARCHITECTURE §8 |
| T-02-11 | 关闭 Q-10：确认「domain 唯一实现」是否成立；若成立，补充「两端一致性测试」具体方案 | ARCHITECTURE 4.3 + OPEN_QUESTIONS |

## 5. 允许修改范围

- `docs/ARCHITECTURE.md`、`docs/decisions/ADR-001-TECH-STACK.md`、`docs/OPEN_QUESTIONS.md`、`docs/PROJECT_PLAN.md` §10。
- `management/*`（台账更新）。

## 6. 禁止修改范围

- 不得修改 `docs/PRD.md` 的冻结需求（如需变更走 PRD 修订流程并登记）。
- 不得编写任何代码或工程配置文件。
- 不得在架构文档中直接下结论修改技术栈（必须走 ADR）。
- 不得引入 ARCHITECTURE §8 之外的新基础设施（如消息队列、服务网格）。

## 7. 技术约束

1. 依赖方向单向：presentation → application → domain；data 实现 domain 接口。
2. 账务计算唯一实现在 `ledger_domain`；服务端只做校验与聚合。
3. 所有跨端一致性只能通过 HTTP API 实现。
4. 新增任何组件必须能回答"不引入它会怎样"。
5. 架构文档中的每个模块必须对应到 FR 编号（无孤儿模块）。

## 8. 预期交付文件

- `docs/ARCHITECTURE.md`（v1.1，含追踪矩阵、错误模型、可观测性、变更清单）
- `docs/decisions/ADR-001-TECH-STACK.md`（状态改为 Accepted-Pending-Human 或 Accepted）
- `docs/OPEN_QUESTIONS.md`（更新 Q-01、Q-09）
- `management/PHASE_STATUS.md`、`management/CHANGELOG.md`

## 9. 验收标准

1. 需求追踪矩阵覆盖 PRD 全部 `[必须]` 需求，无遗漏、无孤儿模块。
2. 依赖矩阵中每个"禁止依赖"都有自动化检查方案（脚本或 linter 规则描述）。
3. 错误模型包含：客户端异常类型表、服务端错误码映射表、用户可见文案规则。
4. ADR-001 状态明确（Proposed → Accepted-Pending-Human），比较维度不少于 8 项，含反向选择条件。
5. 技术栈变更清单为空，或有逐条理由与影响分析。
6. 扩展点评审结论明确：当前设计不阻断 P1/P2 关键能力。

## 10. 测试要求

| 检查 | 方法 |
| --- | --- |
| 追踪矩阵完整性 | 脚本比对 PRD 中 `FR-\d\d-\d` 清单与矩阵第一列 |
| 依赖规则可执行 | 人工审查是否每行都有落地手段 |
| 文档交叉引用有效性 | 检查所有 `docs/*.md` 交叉引用指向的文件真实存在 |
| ADR 结构完整 | 背景/选项/比较/决策/后果/约束齐全 |

## 11. 人工确认事项

1. ADR-001 是否批准（主数据库 PostgreSQL）。
2. 是否同意 `dependency_guard` 的检查方式（脚本 vs linter）。
3. 是否同意 Redis 推迟到 P1。

## 12. 失败处理要求

- 若 ADR 未获批准：ARCHITECTURE 中相关假设标注"待定"，PHASE-03 阻塞，状态置 `BLOCKED`。
- 若发现 PRD 需求无法落到模块：登记 OPEN_QUESTIONS 并回退 PHASE-01 修订，不得强行塞入现有模块。

## 13. 阶段完成条件

1. 第 9 节验收标准全部满足。
2. ADR-001 状态为 Accepted 或 Accepted-Pending-Human（并已记录审批人）。
3. 人工确认架构基线。
4. PHASE_STATUS 更新完毕。

## 14. 下一阶段交接要求

- 交接单需给出：模块清单、依赖规则、数据库选型结论（供 PHASE-03）、API 设计输入（供 PHASE-04）。
- PHASE-03/04/05 可并行启动（均只依赖 02）。