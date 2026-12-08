# PHASE-04 API 与同步协议设计

| 字段 | 内容 |
| --- | --- |
| 阶段编号 | PHASE-04 |
| 阶段名称 | API 契约与同步协议设计 |
| 阶段类型 | 文档 |
| 前置依赖 | PHASE-02、PHASE-03 COMPLETED |
| 当前状态 | NOT_STARTED |

---

## 0. 开卷确认（AGENTS.md §0 强制）

| # | 动作 | 完成 |
| --- | --- | --- |
| 1 | 完整阅读 `AGENTS.md` | [ ] |
| 2 | 阅读 `management/PHASE_STATUS.md`（确认 02、03 为 COMPLETED） | [ ] |
| 3 | 阅读 `management/PHASE_DEPENDENCIES.md` | [ ] |
| 4 | 阅读本提示词 §3 全部"必读文档" | [ ] |
| 5 | 阅读 `docs/ARCHITECTURE.md` §6 依赖矩阵 | [ ] |
| 6 | 填写 `management/HANDOFF_TEMPLATE.md` 第 0 节 | [ ] |

## 1. 阶段目标

1. 把 `docs/API_SPEC.md` 与 `docs/SYNC_PROTOCOL.md` 评审为冻结契约。
2. 让 PHASE-13/14（后端）与 PHASE-15（客户端同步）可"照单实现"，彼此无需口头约定。
3. 明确错误码全集、幂等语义、三向合并与冲突策略（Q-07 已关闭）。

## 2. 前置依赖

- PHASE-02 `COMPLETED`（模块边界）。
- PHASE-03 `COMPLETED`（Schema 冻结，字段名确定）。

## 3. 必读文档

| 文档 | 关注章节 |
| --- | --- |
| `AGENTS.md` | §0、§8 同步规范 |
| `management/PHASE_STATUS.md` / `management/PHASE_DEPENDENCIES.md` / `management/DECISION_LOG.md` | 全文（D-02、D-05） |
| `docs/API_SPEC.md` | 全文（§1.3 错误码、§1.5 时间锚点、§4 同步摘要） |
| `docs/SYNC_PROTOCOL.md` | 全文（§2 双版本、§3 Outbox、§4~§7 报文、§11.5 设备撤销、§13 测试） |
| `docs/DATABASE.md` | §3 全部表与字段、§4 客户端 DDL |
| `docs/ACCOUNTING_RULES.md` | §0 不变量、§4~§7（校验规则 → 错误码） |
| `docs/SECURITY.md` | §2 认证、§3 授权、§9 输入校验 |
| `docs/ARCHITECTURE.md` | §4 后端架构、§5 数据层与同步层 |
| `docs/PRD.md` | FR-10（同步）、FR-13（还款）、FR-14（匿名合并） |

## 4. 详细执行任务

| 序号 | 任务 | 要点 |
| --- | --- | --- |
| T-04-1 | 逐端点复核：方法、路径、鉴权、请求体、响应体、错误码 | 覆盖 auth/users/devices/accounts/categories/transactions/transfers/budgets/stats/export/sync |
| T-04-2 | 建立"账务规则 → 错误码"映射表 | 每条 `R-*` / `INV-*` 至少对应一个错误码 |
| T-04-3 | 固化分页规范与排序白名单 | 列表 API 全覆盖 |
| T-04-4 | 固化幂等规范：`client_op_id` 生成、重放、`IDEMPOTENCY_MISMATCH`、保留期 | SYNC §3.4 O-10/O-11 |
| T-04-5 | 固化版本语义：`base_version` 来源（`sync_base_version`）、409 结构、恢复必带 `base_version` + `restore_epoch` | SYNC §2.1、§9 D-05 |
| T-04-6 | 固化**三向合并**：F/S/W/M 四级字段分类与决策表 T1~T9 | SYNC §6.2/§6.3 |
| T-04-7 | 定义 `push` / `pull` / `bootstrap` / `conflicts` / `resolve` **完整报文**（含错误与边界） | SYNC §4~§7；API_SPEC §4 |
| T-04-8 | 定义冲突解决语义与幂等，确保 resolve **返回权威数据**并产生 `change_log` | SYNC §6.6 R-01~R-06 |
| T-04-9 | 定义匿名本地用户与登录合并流程（含可重入、依赖顺序、唯一冲突重试） | SYNC §8 |
| T-04-10 | 定义设备被撤销后的待同步数据处理 | SYNC §11.5 |
| T-04-11 | 定义导出/导入 API 的 `schema_version` 与错误格式 | API_SPEC §3.7 |
| T-04-12 | 产出 OpenAPI 骨架草案（YAML 片段，不实现服务） | `docs/openapi-draft.yaml`（可选） |
| T-04-13 | 定义 Apifox 导入方式与环境变量约定 | API_SPEC 附录 |
| T-04-14 | 输出"契约测试清单"（端点 × 正常/错误）供 PHASE-14 使用 | API_SPEC §7 |
| T-04-15 | 明确 **MVP 单币种**校验（`currency=CNY`、`currency_scale=2`）与 `CURRENCY_NOT_SUPPORTED` | API_SPEC §1.5、SYNC §11 |
| T-04-16 | 更新台账 | `management/*` |

## 5. 允许修改范围

- `docs/API_SPEC.md`、`docs/SYNC_PROTOCOL.md`、`docs/OPEN_QUESTIONS.md`、可选 `docs/openapi-draft.yaml`。
- `management/*`。

## 6. 禁止修改范围

- 不得编写 FastAPI 代码或 Pydantic 模型（PHASE-13/14）。
- 不得修改数据库 Schema（若需改走 PHASE-03 修订流程）。
- 不得修改账务规则。
- 不得引入新端点之外的实时通道（WebSocket/SSE）。
- 不得恢复 v1.0 已删除的 `client_seq` / `next_push_hint`。

## 7. 技术约束

1. 全部端点 `snake_case` 字段，与数据库字段同名。
2. 所有写操作必须支持幂等；所有更新/删除/恢复必须携带版本。
3. 错误码必须为稳定字符串常量（客户端依赖），全部登记在 API_SPEC §1.3。
4. 同步协议字段变更属破坏性变更，必须 ADR。
5. 分页（page）与游标（cursor）两套机制，禁止混用。
6. 时间必须带本地日期锚点四字段；服务端校验自洽。
7. 冲突记录以服务端为权威，客户端只读镜像。

## 8. 预期交付文件

- `docs/API_SPEC.md`（v1.2 冻结契约）
- `docs/SYNC_PROTOCOL.md`（v2.1 冻结协议，含全部报文与决策表）
- `docs/openapi-draft.yaml`（可选）
- `docs/OPEN_QUESTIONS.md`（Q-07 已关闭；Q-15 结论）
- `management/PHASE_STATUS.md`、`management/CHANGELOG.md`、`management/HANDOFF_TEMPLATE.md`

## 9. 验收标准

1. 每个端点都有完整定义（方法/路径/鉴权/参数/请求体/响应体/错误码/幂等性）。
2. 错误码表包含全部业务错误，且与 ACCOUNTING_RULES 规则一一可追溯。
3. 同步协议覆盖：Outbox、增量游标、幂等、双版本、三向合并、冲突、删除传播、首次同步、断网恢复、匿名合并、状态机。
4. **SY-T1 ~ SY-T22 每条都能指出"由哪一节保证"**（不得有"无协议支撑"的用例）。
5. 每个同步状态都有明确转换规则（SYNC §6.5 与 §12.1 两张表）。
6. Q-07 已关闭并写入文档。
7. 契约测试清单覆盖全部端点 × 正常/错误。
8. 报文中的字段名全部存在于 DATABASE（脚本可校验）。

## 10. 测试要求

| 检查 | 方法 |
| --- | --- |
| 端点清单完整 | 与 PRD FR 编号交叉核对 |
| 错误码唯一 | 脚本检查重复与未被引用 |
| 字段与 Schema 一致 | `scripts/check_consistency.ps1` 比对 API body 字段与 DATABASE 列名 |
| 协议可测 | 每条 `SY-T` 断言可写出具体请求序列（人工逐条） |
| 状态机完备 | 列出所有状态对，确认每对都有定义（无遗漏转换） |
| 无遗留字段 | `Select-String -Pattern "client_seq\|next_push_hint"` 必须为 0 命中 |

## 11. 人工确认事项

1. API 契约冻结（冻结后变更走 ADR）。
2. F 级字段清单是否完整（金额/账户/币种/交易类型/账务明细）。
3. 同步批量与大小限制（200 op / 1MB）是否可接受。
4. Q-15 字段分级是否用共享 JSON 配置。

## 12. 失败处理要求

- 若某需求无法通过"普通 CRUD + 同步"满足：登记 OPEN_QUESTIONS，评估是否新增端点；不得改协议语义而不记录。
- 若 Q-07 未决：协议中对应条目标注"待定"，PHASE-15 相关验收项置阻塞（当前已决，不适用）。
- 若发现"文档说能实现但报文缺字段"：**必须补字段**，不得只加一句"实现时确定"。

## 13. 阶段完成条件

1. §9 全部满足。
2. API_SPEC 与 SYNC_PROTOCOL 顶部标记 `Frozen v1.2` / `Frozen v2.1`。
3. 测试命令已运行并记录输出。
4. 人工确认。

## 14. 下一阶段交接要求

- 交接单需给出：端点清单、错误码清单、同步报文字段表、状态机图、契约测试清单。
- PHASE-06 需按此产出 API client 骨架；PHASE-13/14 需按此实现服务端；PHASE-15 需按此实现同步引擎。
