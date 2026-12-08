# PHASE-04 API 与同步协议设计

| 字段 | 内容 |
| --- | --- |
| 阶段编号 | PHASE-04 |
| 阶段名称 | API 契约与同步协议设计 |
| 阶段类型 | 文档 |
| 前置依赖 | PHASE-02、PHASE-03 COMPLETED |

---

## 1. 阶段目标

1. 把 `docs/API_SPEC.md` 与 `docs/SYNC_PROTOCOL.md` 评审为冻结契约。
2. 让 PHASE-13/14（后端）与 PHASE-15（客户端同步）可"照单实现"，彼此无需口头约定。
3. 明确错误码全集、幂等语义、冲突策略（Q-07 关闭）。

## 2. 前置依赖

- PHASE-02 `COMPLETED`（模块边界）。
- PHASE-03 `COMPLETED`（Schema 冻结，字段名确定）。

## 3. 必读文档

| 文档 | 关注章节 |
| --- | --- |
| docs/API_SPEC.md | 全文 |
| docs/SYNC_PROTOCOL.md | 全文 |
| docs/DATABASE.md | 全部表与字段 |
| docs/ACCOUNTING_RULES.md | §4-§7（校验规则 → 错误码） |
| docs/SECURITY.md | §2 认证、§3 授权 |
| docs/ARCHITECTURE.md | §4 后端架构、§5 数据层与同步层 |

## 4. 详细执行任务

| 序号 | 任务 | 要点 |
| --- | --- | --- |
| T-04-1 | 逐个端点复核：方法、路径、鉴权、请求体、响应体、错误码 | 覆盖 auth/accounts/categories/transactions/transfers/budgets/stats/export/sync |
| T-04-2 | 建立"账务规则 → 错误码"映射表 | ACCOUNTING_RULES 每条 R-* 至少对应一个错误码 |
| T-04-3 | 固化分页规范与排序白名单 | 列表 API 全覆盖 |
| T-04-4 | 固化幂等规范：`client_op_id` 生成规则、重放响应、保留期 | 与 SYNC_PROTOCOL §3 一致 |
| T-04-5 | 固化版本检测规范：`base_version` 必填范围、409 响应结构 | 与 SYNC_PROTOCOL §6 一致 |
| T-04-6 | 关闭 Q-07（金额冲突策略），写入 SYNC_PROTOCOL §6.2 | 需人工确认 |
| T-04-7 | 定义 sync push/pull/bootstrap 完整报文与边界（大小、批量、分页） | API_SPEC §4 |
| T-04-8 | 定义冲突解决 API 与冲突查询 API 的语义与幂等 | API_SPEC §4 |
| T-04-9 | 定义导出/导入 API 的 schema_version 与错误格式 | API_SPEC §3.7 |
| T-04-10 | 产出 OpenAPI 骨架草案（YAML 片段，不实现服务） | `docs/openapi-draft.yaml`（可选） |
| T-04-11 | 定义 Apifox 导入方式与环境变量约定 | API_SPEC 附录 |
| T-04-12 | 输出"契约测试清单"（端点 × 正常/错误用例）供 PHASE-14 使用 | API_SPEC §7 扩展 |

## 5. 允许修改范围

- `docs/API_SPEC.md`、`docs/SYNC_PROTOCOL.md`、`docs/OPEN_QUESTIONS.md`、可选 `docs/openapi-draft.yaml`。
- `management/*`。

## 6. 禁止修改范围

- 不得编写 FastAPI 代码或 Pydantic 模型（PHASE-13/14）。
- 不得修改数据库 Schema（若需改走 PHASE-03 修订流程）。
- 不得修改账务规则。
- 不得引入新端点之外的实时通道（WebSocket/SSE）。

## 7. 技术约束

1. 全部端点 `snake_case` 字段，与数据库字段同名。
2. 所有写操作必须支持幂等；所有更新必须携带版本。
3. 错误码必须为稳定字符串常量（客户端依赖）。
4. 同步协议中的字段变更属于破坏性变更，必须 ADR。
5. 分页与游标是两套机制，禁止混用（列表用 page，同步用 cursor）。

## 8. 预期交付文件

- `docs/API_SPEC.md`（v1.1 冻结契约）
- `docs/SYNC_PROTOCOL.md`（v1.1 冻结协议，含 Q-07 结论）
- `docs/openapi-draft.yaml`（可选）
- `docs/OPEN_QUESTIONS.md`（Q-07 关闭）
- `management/PHASE_STATUS.md`、`management/CHANGELOG.md`

## 9. 验收标准

1. 每个端点都有完整定义（方法/路径/鉴权/参数/请求体/响应体/错误码/幂等性）。
2. 错误码表包含全部业务错误，且与 ACCOUNTING_RULES 规则一一可追溯。
3. 同步协议覆盖：Outbox、增量游标、幂等、版本检测、冲突、删除传播、首次同步、断网恢复、状态机。
4. SY-T1..T12 全部有对应的协议语义支撑（每条能指出"由哪一节保证"）。
5. Q-07 已关闭并写入文档。
6. 契约测试清单覆盖全部端点 × 正常/错误。

## 10. 测试要求

| 检查 | 方法 |
| --- | --- |
| 端点清单完整 | 与 PRD FR 编号交叉核对 |
| 错误码唯一 | 脚本检查重复与未被引用 |
| 字段与 Schema 一致 | 比对 API body 字段与 DATABASE 列名 |
| 协议可测 | 每条 SY-T 断言可写出具体请求序列 |

## 11. 人工确认事项

1. API 契约冻结（冻结后变更走 ADR）。
2. Q-07 结论（金额冲突是否允许自动合并）。
3. 同步批量与大小限制是否可接受。

## 12. 失败处理要求

- 若某需求无法通过"普通 CRUD + 同步"满足：登记到 OPEN_QUESTIONS，评估是否新增端点；不得改协议语义而不记录。
- 若 Q-07 未决：协议中对应条目标注"待定"，PHASE-15 相关验收项置为阻塞。

## 13. 阶段完成条件

1. 第 9 节全部满足。
2. API_SPEC 与 SYNC_PROTOCOL 顶部标记"Frozen v1.1"。
3. 人工确认。
4. PHASE_STATUS 更新。

## 14. 下一阶段交接要求

- 交接单需给出：端点清单、错误码清单、同步报文字段表、契约测试清单。
- PHASE-06 需按此产出 API client 骨架；PHASE-13/14 需按此实现服务端。