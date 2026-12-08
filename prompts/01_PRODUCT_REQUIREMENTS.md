# PHASE-01 产品需求确认

| 字段 | 内容 |
| --- | --- |
| 阶段编号 | PHASE-01 |
| 阶段名称 | 产品需求确认与冻结 |
| 阶段类型 | 文档 |
| 前置依赖 | PHASE-00 COMPLETED |

---

## 1. 阶段目标

1. 把 `docs/PRD.md` 从"初稿"推进到**可执行、可验收、可评审**的冻结版本。
2. 补齐用户故事、验收用例、异常场景、边界条件，使 PHASE-08/11/12 能直接据此编写测试。
3. 确认 MVP 范围与 P1/P2/P3 边界，杜绝高级功能渗入 MVP。

## 2. 前置依赖

- PHASE-00 `COMPLETED`（文档基线存在且被批准）。

## 3. 必读文档

| 文档 | 关注章节 |
| --- | --- |
| AGENTS.md | 全文（尤其 §12 人工确认、§13 禁止事项） |
| docs/PROJECT_PLAN.md | §4 用户场景、§7 MVP、§8 优先级 |
| docs/PRD.md | 全文 |
| docs/ACCOUNTING_RULES.md | §3-§7（需求必须与之相容） |
| docs/GLOSSARY.md | 术语统一 |

## 4. 详细执行任务

| 序号 | 任务 | 产出位置 |
| --- | --- | --- |
| T-01-1 | 逐条复核 FR-01 ~ FR-12，把 `[建议]` 逐条给出结论（采纳/修改/剔除） | PRD 新增"需求评审记录"表 |
| T-01-2 | 为每个 FR 补充"用户故事（As a… I want… so that…）" | PRD §3 各小节 |
| T-01-3 | 为每个 FR 编写至少 1 条 Given/When/Then 验收用例，编号 `AC-FRxx-y` | PRD 新增 §附录 A |
| T-01-4 | 补齐异常场景 E-01 ~ E-12 的处理动作与提示文案 | PRD §5 |
| T-01-5 | 明确 MVP 边界清单（做/不做），与 P1/P2/P3 对齐 | PRD §6 |
| T-01-6 | 明确"未登录可用"的具体交互（本地数据、登录合并、退出登录后数据归属） | PRD §4 |
| T-01-7 | 明确金额输入、展示、跨时区统计的规则 | PRD 新增"数值与时间规范" |
| T-01-8 | 收集所有待确认需求并登记 | docs/OPEN_QUESTIONS.md |
| T-01-9 | 更新 PROJECT_PLAN §7/§8（如范围有调整） | PROJECT_PLAN |
| T-01-10 | 在 `management/PHASE_STATUS.md` 登记交付与测试 | PHASE_STATUS |

## 5. 允许修改范围

- `docs/PRD.md`、`docs/PROJECT_PLAN.md`（仅 §7/§8 范围边界）、`docs/OPEN_QUESTIONS.md`、`management/PHASE_STATUS.md`、`management/CHANGELOG.md`。
- 可新增 `docs/USE_CASES.md`（若验收用例过多，独立成文）。

## 6. 禁止修改范围

- 不得修改 `docs/ARCHITECTURE.md`、`DATABASE.md`、`API_SPEC.md`、`SYNC_PROTOCOL.md`（属后续阶段）。
- 不得引入新功能到 MVP（AI、OCR、家庭共享、多币种、附件、标签、周期账单、分期、银行直连）。
- 不得修改 AGENTS.md 的技术栈约束。

## 7. 技术约束

1. 需求必须与 `ACCOUNTING_RULES.md` 相容；若冲突，登记冲突而非直接改规则。
2. 所有需求必须有可验证的验收标准（可量化或可判定）。
3. 金额一律整数最小单位；时间一律 UTC 存储、本地展示。
4. 需求描述不得出现实现细节（如"使用 Drift 视图"），保持产品视角。

## 8. 预期交付文件

- `docs/PRD.md`（v1.1，状态：Approved-Pending / 待人工签字）
- `docs/USE_CASES.md`（可选）
- `docs/OPEN_QUESTIONS.md`（更新需求类问题）
- `management/PHASE_STATUS.md`、`management/CHANGELOG.md`（更新）

## 9. 验收标准

1. 每条 `[必须]` 需求都有唯一编号、验收标准与验收用例。
2. 所有 `[建议]` 项均已给出结论，不再残留歧义标注。
3. 异常场景 E-01 ~ E-12 均有明确处理动作与用户可见文案。
4. MVP/ P1 / P2 / P3 边界清晰，无重叠。
5. 未登录流程（记账 → 注册 → 合并）被完整描述，含失败与重试。
6. 文档内部无"TBD"或空章节（除已登记 OPEN_QUESTIONS 的问题）。

## 10. 测试要求

文档阶段以"可执行性检查"代替代码测试：

| 检查 | 方法 |
| --- | --- |
| 需求编号唯一 | `Select-String -Pattern "FR-\d\d-\d" | Group-Object | Where Count -gt 1` |
| 每个 FR 有验收用例 | 脚本比对 FR 清单与 AC 清单 |
| 场景覆盖 | 人工核对 S1–S10 每条至少有 1 条 AC |
| 术语一致 | 按 GLOSSARY 检查禁用词 |
| MARKDOWN 结构 | 标题层级连续、表格列数一致 |

## 11. 人工确认事项

1. PRD 冻结签字（人工）。
2. 需求类 OPEN_QUESTIONS 的结论。
3. 若有需求引入新依赖或影响技术栈 → 必须停下确认。

## 12. 失败处理要求

- 若某需求无法验收（模糊／不可判定）：标记为 `NEEDS_DECISION` 并登记 OPEN_QUESTIONS，不得自行删减。
- 若发现 PRD 与 ACCOUNTING_RULES 冲突：以 ACCOUNTING_RULES 为准，并登记修改建议。
- 若人工未确认：状态保持 `REVIEW_REQUIRED`，不得进入 PHASE-02。

## 13. 阶段完成条件

1. 第 9 节验收标准全部满足。
2. PRD 状态更新为"Approved（待签字）"或"Approved（已签字）"。
3. PHASE_STATUS 记录交付文件与检查结果。
4. 人工确认 PRD 冻结。

## 14. 下一阶段交接要求

- 交接单需列明：冻结的需求编号清单、仍开放的 OPEN_QUESTIONS、对 ARCHITECTURE 的输入（模块边界提示）。
- PHASE-02 开始前，架构任务必须能直接引用 PRD 的需求编号。