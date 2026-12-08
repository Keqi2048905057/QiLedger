# PHASE-01 产品需求确认

| 字段 | 内容 |
| --- | --- |
| 阶段编号 | PHASE-01 |
| 阶段名称 | 产品需求确认与冻结 |
| 阶段类型 | 文档 |
| 前置依赖 | PHASE-00 COMPLETED |
| 当前状态 | NOT_STARTED |

---

## 0. 开卷确认（AGENTS.md §0 强制）

| # | 动作 | 完成 |
| --- | --- | --- |
| 1 | 完整阅读 `AGENTS.md` | [ ] |
| 2 | 阅读 `management/PHASE_STATUS.md`（确认 PHASE-00 为 COMPLETED） | [ ] |
| 3 | 阅读 `management/PHASE_DEPENDENCIES.md` | [ ] |
| 4 | 阅读本提示词 §3 全部"必读文档" | [ ] |
| 5 | 阅读 `docs/ARCHITECTURE.md` §6（本阶段不涉及代码，可标注 N/A） | [ ] |
| 6 | 填写 `management/HANDOFF_TEMPLATE.md` 第 0 节 | [ ] |

## 1. 阶段目标

1. 把 `docs/PRD.md` 从"初稿"推进到**可执行、可验收、可评审**的冻结版本。
2. 补齐用户故事、验收用例、异常场景、边界条件，使 PHASE-08/11/12 能直接据此编写测试。
3. 确认 MVP 范围与 P1/P2/P3 边界，杜绝高级功能渗入 MVP。

## 2. 前置依赖

- PHASE-00 `COMPLETED`（文档基线存在且被批准，全部 B/E 类整改关闭）。
- `management/PHASE_STATUS.md` 中 PHASE-00 状态为 `COMPLETED`（非 `REVIEW_REQUIRED`）。

## 3. 必读文档

| 文档 | 关注章节 |
| --- | --- |
| `AGENTS.md` | 全文（尤其 §0、§13 状态机、§14 禁止事项） |
| `management/PHASE_STATUS.md` / `management/PHASE_DEPENDENCIES.md` | 全文 |
| `management/DECISION_LOG.md` | DL-06 ~ DL-12（E 类决策） |
| `docs/PRD.md` | 全文（FR-01 ~ FR-14、S1 ~ S12、E-01 ~ E-16） |
| `docs/PROJECT_PLAN.md` | §4 场景、§6 功能全景、§7 MVP、§8 优先级 |
| `docs/ACCOUNTING_RULES.md` | §0 不变量、§2 账户符号、§4 退款、§5 转账、§7 统计口径 |
| `docs/GLOSSARY.md` | 术语统一 |
| `docs/OPEN_QUESTIONS.md` | 未决项（Q-11、Q-12） |

## 4. 详细执行任务

| 序号 | 任务 | 产出位置 |
| --- | --- | --- |
| T-01-1 | 逐条复核 FR-01 ~ FR-14，把 `[建议]` 逐条给出结论（采纳/修改/剔除） | PRD 新增"需求评审记录"表 |
| T-01-2 | 为每个 FR 补充用户故事（As a… I want… so that…） | PRD §3 各小节 |
| T-01-3 | 为每个 FR 编写至少 1 条 Given/When/Then 验收用例，编号 `AC-FRxx-y` | PRD 新增附录 A |
| T-01-4 | 补齐异常场景 E-01 ~ E-16 的处理动作与提示文案 | PRD §5 |
| T-01-5 | 核对 MVP 边界清单（PRD §6）与 PROJECT_PLAN §8 **逐条一致**，不一致即修 | PRD §6、PROJECT_PLAN §8 |
| T-01-6 | 明确"未登录可用"的具体交互（本地数据、登录合并 FR-14、退出登录后数据归属） | PRD §4、SYNC_PROTOCOL §8 |
| T-01-7 | 明确金额输入/展示/跨时区统计规则（本地日期锚点） | PRD 新增"数值与时间规范" |
| T-01-8 | 验证场景 S1 ~ S12 每条至少有 1 条 AC 覆盖 | 附录 A |
| T-01-9 | 收集待确认需求并登记（Q-11、Q-12 等） | `docs/OPEN_QUESTIONS.md` |
| T-01-10 | 若范围调整，同步 ARCHITECTURE 的模块映射 | `docs/ARCHITECTURE.md` |
| T-01-11 | 更新台账（状态、交付、测试、变更日志、交接单） | `management/*` |

## 5. 允许修改范围

- `docs/PRD.md`、`docs/PROJECT_PLAN.md`（仅 §7/§8 范围边界）、`docs/OPEN_QUESTIONS.md`、`docs/GLOSSARY.md`。
- `management/PHASE_STATUS.md`、`management/CHANGELOG.md`、`management/HANDOFF_TEMPLATE.md`。
- 可新增 `docs/USE_CASES.md`（验收用例过多时独立成文）。

## 6. 禁止修改范围

- 不得修改 `docs/DATABASE.md`、`docs/API_SPEC.md`、`docs/SYNC_PROTOCOL.md`、`docs/ACCOUNTING_RULES.md`（属后续阶段冻结契约；发现问题登记而非直接改）。
- 不得引入新功能到 MVP（AI、OCR、家庭共享、多币种、附件、标签、周期账单、分期、银行直连）。
- 不得修改 `AGENTS.md` 的技术栈约束。
- 不得编写任何代码。

## 7. 技术约束

1. 需求必须与 `ACCOUNTING_RULES.md` 相容；冲突时登记而非直接改规则。
2. 所有需求必须有可验证的验收标准（可量化或可判定）。
3. 金额一律整数最小单位；时间采用本地日期锚点（`occurred_local_date`）。
4. 需求描述不得出现实现细节（如"使用 Drift 视图"），保持产品视角。
5. **MVP 不验证邮箱**（E-06）；**MVP 不提供服务器地址配置**（E-05）。

## 8. 预期交付文件

- `docs/PRD.md`（v1.2，状态：Approved-Pending / 待人工签字）
- `docs/USE_CASES.md`（可选）
- `docs/OPEN_QUESTIONS.md`（更新需求类问题）
- `management/PHASE_STATUS.md`、`management/CHANGELOG.md`、`management/HANDOFF_TEMPLATE.md`

## 9. 验收标准

1. 每条 `[必须]` 需求都有唯一编号、验收标准与验收用例。
2. 所有 `[建议]` 项均已给出结论，不再残留歧义标注。
3. 异常场景 E-01 ~ E-16 均有明确处理动作与用户可见文案。
4. MVP / P1 / P2 / P3 边界清晰，PRD §6 与 PROJECT_PLAN §8 逐条一致，无"不做 vs P1"并存。
5. 未登录流程（记账 → 注册 → 合并 FR-14）完整描述，含失败与重试。
6. 文档内部无 "TBD" 或空章节（除已登记 OPEN_QUESTIONS 的条目）。

## 10. 测试要求

文档阶段以"可执行性检查"代替代码测试：

| 检查 | 方法 |
| --- | --- |
| 需求编号唯一 | `Select-String -Path docs/PRD.md -Pattern "FR-\d\d-\d" \| Group-Object \| Where-Object Count -gt 1` |
| 每个 FR 有验收用例 | 脚本比对 FR 清单与 AC 清单 |
| 场景覆盖 | 核对 S1–S12 每条至少 1 条 AC |
| 边界一致 | 比对 PRD §6 与 PROJECT_PLAN §8 的条目集合（差集必须为空） |
| 术语一致 | 按 `docs/GLOSSARY.md` 检查禁用词 |
| Markdown 结构 | 标题层级连续、表格列数一致 |

## 11. 人工确认事项

1. PRD 冻结签字（人工）。
2. 需求类 OPEN_QUESTIONS 的结论（Q-11、Q-12）。
3. 若引入新依赖或影响技术栈 → 必须停下确认。

## 12. 失败处理要求

- 若某需求无法验收（模糊/不可判定）：标记 `NEEDS_DECISION` 并登记 OPEN_QUESTIONS，不得自行删减。
- 若发现 PRD 与 ACCOUNTING_RULES 冲突：以 ACCOUNTING_RULES 为准，并登记修改建议。
- 若人工未确认：状态保持 `REVIEW_REQUIRED`，不得进入 PHASE-02。

## 13. 阶段完成条件

1. §9 验收标准全部满足。
2. PRD 状态更新为 "Approved（待签字）" 或 "Approved（已签字）"。
3. 测试命令已实际运行，输出摘要入交接单。
4. 人工确认 PRD 冻结。

## 14. 下一阶段交接要求

- 交接单需列明：冻结的需求编号清单、仍开放的 OPEN_QUESTIONS、对 ARCHITECTURE 的输入（模块边界提示）。
- PHASE-02 开始前，架构任务必须能直接引用 PRD 的需求编号。
