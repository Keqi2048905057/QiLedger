# PHASE-01 阶段交接单（PHASE-01-HANDOFF）

> 依据 `management/HANDOFF_TEMPLATE.md` 填写。本单覆盖 PHASE-01「产品需求确认与冻结」。
> 阶段状态：**REVIEW_REQUIRED**（Agent 不自行置为 COMPLETED，等待发起人签字）。

## 0. 开卷确认（AGENTS.md §0）

| # | 动作 | 完成 | 证据 |
| --- | --- | --- | --- |
| 1 | 完整阅读 `AGENTS.md` | [x] | 全文 266 行（§0、§2、§7、§8、§11、§13、§14） |
| 2 | 阅读 `management/PHASE_STATUS.md`，确认前置阶段均为 `COMPLETED` | [x] | §0：PHASE-00 = `COMPLETED`（DL-18）；PHASE-01 = `NOT_STARTED`（启动前） |
| 3 | 阅读 `management/PHASE_DEPENDENCIES.md` | [x] | §1 依赖表、§3 硬门禁、§6 设备管理职责 |
| 4 | 阅读当前阶段提示词 §3 全部"必读文档" | [x] | `prompts/01_PRODUCT_REQUIREMENTS.md` §3：AGENTS、PHASE_STATUS、PHASE_DEPENDENCIES、DECISION_LOG、PRD、PROJECT_PLAN、ACCOUNTING_RULES、GLOSSARY、OPEN_QUESTIONS 全部读完 |
| 5 | 阅读 `docs/ARCHITECTURE.md` §6 依赖矩阵 | [x] | 文档阶段，已核对（本阶段不产生代码，不改依赖方向） |
| 6 | 本模板已完整填写 | [x] | 本文件 |

补充阅读（超出最低要求，用于消除歧义）：`docs/SYNC_PROTOCOL.md`（§1~§13）、`docs/UI_UX_SPEC.md`、`docs/UI_COMPONENTS.md`、`docs/TEST_PLAN.md`、`docs/DATABASE.md`（字段核对）、`management/PHASE00_FINAL_ACCEPTANCE.md`、`management/HANDOFF_PHASE00.md`、`management/DECISION_LOG.md`、`management/CHANGELOG.md`、`scripts/check_consistency.ps1`。

## 1. 基本信息

| 项 | 内容 |
| --- | --- |
| 阶段编号 | PHASE-01 |
| 阶段名称 | 产品需求确认与冻结 |
| 执行日期 | 2026-12-08（启动 20:10） |
| 执行 Agent | Ledger Agent（DSH） |
| 前置阶段状态 | PHASE-00 = `COMPLETED`（是） |
| 本阶段状态 | **REVIEW_REQUIRED** |

### 1.1 启动前置检查（实际检查结果）

| # | 检查项 | 结果 | 证据 |
| --- | --- | --- | --- |
| 1 | PHASE-00 是否为 `COMPLETED` | **通过** | `management/PHASE_STATUS.md` §0 行 PHASE-00；`management/DECISION_LOG.md` DL-18 |
| 2 | PHASE-01 是否为 `NOT_STARTED` | **通过**（启动前） | `management/PHASE_STATUS.md` §0；本轮已按授权改为 `IN_PROGRESS` |
| 3 | PHASE-00 最终交接单是否存在 | **通过** | `management/HANDOFF_PHASE00.md`（128 行，含 §0~§12） |
| 4 | B 类与 E 类必须修改项是否全部解除 | **通过** | `management/PHASE00_REMEDIATION.md` §4：B 31/31 FIXED、E 7/7 FIXED、BLOCKED 0；脚本 `10c.coverage` 通过 |
| 5 | D-01~D-11 决策状态是否正确 | **通过（含 1 处格式缺陷，已修）** | `DECISION_LOG.md` §4.1：10 项已确认、D-03 OPEN；表格曾被说明段切断，已修复（Q-26） |
| 6 | D-03 是否仍保留 PHASE-06 硬门禁 | **通过** | `DECISION_LOG.md` DL-21；`OPEN_QUESTIONS.md` Q-08；`prompts/06_PROJECT_SCAFFOLD.md` 第 34/145 行 |
| 7 | 当前 PRD 是否为 R1 整改后的最新版本 | **通过** | 启动前 `docs/PRD.md` = v1.1（PHASE-00-R1 整改版），本轮升 v1.2 |
| 8 | 是否存在阻塞 PHASE-01 的 OPEN_QUESTIONS | **通过（无阻塞）** | Q-21/Q-22 截止 PHASE-04；Q-08 截止 PHASE-06；Q-11/12/15~20 均属后续阶段 |

### 1.2 与最终验收报告不一致的实际文件（先列出，未静默覆盖）

| # | 差异 | 实际文件证据 | 处理 |
| --- | --- | --- | --- |
| D-1 | `DECISION_LOG.md` §4.1 表格被"编号消歧"段落切断，D-04~D-11 渲染脱离表格 | 修复前第 73~75 行 | 已把说明段移至表后，**内容零变更**；登记 Q-26 |
| D-2 | `GLOSSARY.md` 两处"净资产"定义冲突：一处仍为 `Σ资产 − Σ负债应还` | 修复前第 20 行 vs 第 50 行 | 已按 INV-08 统一为带符号求和，并删除重复条目；记 CHANGELOG |
| D-3 | `UI_UX_SPEC.md` §4 文字写"19 个页面"，同表为 P01–P21、后文写 21 | 修复前第 109 行 | 已按表格行数改为 21；登记 Q-25 |
| D-4 | `PROJECT_PLAN.md` §14 页面表仅 14 行，却声明"21 页逐行对齐"；且引用"PRD §7"指代页面清单（PRD §7 实为全局验收标准） | 修复前第 300~317 行 | 已重写为 P01–P21 共 21 行并修正引用 |
| D-5 | `PRD.md` `FR-12` 使用 `4a/4b/4c` 子编号，无法通过"FR-\\d\\d-\\d"唯一性机械校验 | 修复前第 172~174 行 | 已重整为纯数字并保留映射（附录 B）；登记 Q-24 |
| D-6 | `PRD.md` 缺"退出登录数据归属""导入重复处理""保存防重复""回收站入口"需求 | 逐项检查 FR-01~FR-14 后发现 | 新增 FR-03-7 / FR-06-5 / FR-10-11 / FR-11-8（只增不删） |

> 以上 6 项均为**文档缺陷**，不涉及账务公式、同步算法、数据库结构或技术选型；未修改 `ACCOUNTING_RULES.md`、`SYNC_PROTOCOL.md`、`DATABASE.md`、`API_SPEC.md`、`AGENTS.md`。

## 2. 本阶段目标

1. 把 `docs/PRD.md` 从初稿推进为**可执行、可验收、可评审**的冻结候选版本。
2. 补齐用户故事、验收用例、异常场景、边界条件，使 PHASE-08/11/12 能直接据此写测试。
3. 确认 MVP 范围与 P1/P2/P3 边界，杜绝高级功能渗入 MVP。

## 3. 已完成任务

| 序号 | 任务 | 提示词编号 | 完成情况 | 证据 |
| --- | --- | --- | --- | --- |
| 1 | 逐条复核 FR-01~FR-14，`[建议]` 逐条给结论 | T-01-1 | 完成 | PRD §13.1（FR-04-4 定案为 `[必须]`，语义不变）；§13.2 逐域结论 |
| 2 | 为每个 FR 补用户故事 | T-01-2 | 完成 | PRD §2.4（US-01~US-12）+ 每个 FR 的"用户故事"段 |
| 3 | 为每个 FR 写 Given/When/Then 验收用例 | T-01-3 | 完成 | PRD 附录 A：`AC-FR01-1`~`AC-FR14-6` 共 **96** 条，1:1 对应 |
| 4 | 补齐异常场景处理动作与提示文案 | T-01-4 | 完成 | PRD §5：E-01~E-32（原 16 条语义保留 + 新增 16 条），每条含行为/文案/关联/用例 |
| 5 | 核对 MVP 边界与 PROJECT_PLAN §8 逐条一致 | T-01-5 | 完成 | PRD §6 与 PLAN §8 的 P0/P1/P2/P3 条目集合由脚本比对，差集为空 |
| 6 | 明确"未登录可用"的具体交互 | T-01-6 | 完成 | PRD FR-14、§4.1、§11.1；退出登录与切换账号见 FR-10-11 |
| 7 | 明确金额/展示/跨时区统计规则 | T-01-7 | 完成 | PRD §12（12.1~12.5）+ AC-NUM-01~06 |
| 8 | 验证 S1~S12 每条至少 1 条 AC 覆盖 | T-01-8 | 完成（扩展为 S1~S18） | PRD §2.3 覆盖列 + §14 矩阵 + 脚本 `6.scenario` |
| 9 | 收集待确认需求并登记 | T-01-9 | 完成 | `docs/OPEN_QUESTIONS.md` v2.2：新增 Q-23~Q-26，更新人工确认清单 |
| 10 | 范围调整时同步 ARCHITECTURE 模块映射 | T-01-10 | **N/A（无架构变更）** | 本轮未新增模块、未改依赖方向；`ARCHITECTURE.md` §6 未动 |
| 11 | 更新台账（状态/交付/测试/变更/交接） | T-01-11 | 完成 | `PHASE_STATUS.md` v2.2、`CHANGELOG.md`、本文件 |

### 3.1 任务书专项任务对照（发起人本轮要求）

| 任务 | 交付位置 | 状态 |
| --- | --- | --- |
| 任务 1 用户与使用场景（个人/多设备/离线/收支/账户/信用卡/统计/预算/丢设备） | PRD §2.1~§2.4（S1~S18、US-01~US-12） | 完成 |
| 任务 2 完整功能需求（17 类逐项检查，含 FR-13/FR-14，不删编号） | PRD §3（14 域 / 96 条，12 项要素齐全） | 完成 |
| 任务 3 Android 与 Windows 功能矩阵 | PRD §10（A/B/C/D/E 五类 + AC-PLAT-01~10） | 完成 |
| 任务 4 MVP 边界（P0~P3，解决标签/附件/周期/多币种/家庭/AI/OCR/自托管） | PRD §6 + §6.1 + §6.2；PLAN §8 同步 | 完成 |
| 任务 5 账务需求（严格遵循 ACCOUNTING_RULES） | PRD 各 FR 的"业务规则"只引用 `INV-*`/`R-*`；§12.2/§12.3 | 完成 |
| 任务 6 离线与同步需求（遵循 SYNC v2.0） | PRD §11（11.1~11.8，AC-SY-01~14） | 完成 |
| 任务 7 异常场景（≥15 类指定场景） | PRD §5（E-01~E-32） | 完成 |
| 任务 8 需求追踪矩阵 | PRD §14（96 行 × 8 列 + §14.4 反向检查） | 完成 |

## 4. 修改文件

| 文件 | 变更类型 | 说明 |
| --- | --- | --- |
| `docs/PRD.md` | **重写（v1.1 → v1.2）** | 14 域 96 条需求、S1~S18、E-01~E-32、§10 平台矩阵、§11 离线同步、§12 数值时间、§13 评审记录、§14 追踪矩阵、附录 A/B/C |
| `docs/PROJECT_PLAN.md` | 修改（v1.2 → v1.3） | §7/§8 边界与 PRD §6 逐条一致；§14 页面表重写为 P01–P21；§19 阶段 01 验收标准更新；文档状态与依据 |
| `docs/OPEN_QUESTIONS.md` | 修改（v2.1 → v2.2） | 新增 Q-23~Q-26；状态取值新增 `FIXED-PENDING-CONFIRM`；人工确认清单与历史去向更新 |
| `docs/GLOSSARY.md` | 修改 | 修正"净资产"定义（INV-08）；删除重复条目；新增 待同步/冲突中心/需求编号/MVP 边界 4 条 |
| `docs/UI_UX_SPEC.md` | 修改（1 处） | §4 页面计数 19 → 21（笔误修正，登记 Q-25） |
| `management/DECISION_LOG.md` | 修改（格式） | §4.1 说明段移至表后，D-04~D-11 恢复表格渲染；**内容零变更**（登记 Q-26） |
| `management/PHASE_STATUS.md` | 修改（v2.1 → v2.2） | PHASE-01 启动与交付、§2 PHASE-01 详情、§3 新增 Q-23~Q-26、§5 历史 |
| `management/CHANGELOG.md` | 追加 | PHASE-01 条目（新增/修改/验证/未决） |
| `README.md` | 修改（状态同步） | 当前阶段改为 PHASE-01 `REVIEW_REQUIRED`；下一步改为"审核并签字 PRD v1.2"；交付边界说明更新 |
| `management/handoffs/PHASE-01-HANDOFF.md` | **新增** | 本文件 |
| `scripts/check_phase01_requirements.py` | **新增** | PHASE-01 可执行性检查（29 项） |
| `scripts/check_phase00_trace.ps1` | 修改（1 条断言） | 原断言"PHASE-01 必须保持 NOT_STARTED"是 PHASE-00 时代的门禁，在发起人授权启动后必然为假；改为"PHASE-01 只能是 `IN_PROGRESS`/`REVIEW_REQUIRED`（不得由 Agent 置 `COMPLETED`）"，保留"不得自动启动"的原意 |

> 未修改（本阶段禁止）：`AGENTS.md`、`docs/ACCOUNTING_RULES.md`、`docs/SYNC_PROTOCOL.md`、`docs/DATABASE.md`、`docs/API_SPEC.md`、`docs/ARCHITECTURE.md`、`docs/UI_COMPONENTS.md`、`docs/SECURITY.md`、`docs/TEST_PLAN.md`、`prompts/*`、任何 `client/`、`backend/`、`deploy/` 代码与配置。

## 5. 测试命令与结果（真实运行）

| # | 命令 | 执行位置 | 结果 | 输出摘要 |
| --- | --- | --- | --- | --- |
| 1 | `python scripts/check_phase01_requirements.py` | 仓库根 | **通过** | `29 / 29 passed`，`RESULT: ALL CHECKS PASSED` |
| 2 | `powershell -NoProfile -ExecutionPolicy Bypass -File scripts/check_consistency.ps1` | 仓库根 | **通过** | `97 / 97 passed`，`RESULT: ALL CHECKS PASSED` |
| 3 | `powershell -NoProfile -ExecutionPolicy Bypass -File scripts/check_c_coverage.ps1` | 仓库根 | **通过** | C 33/33；F 8/8（triage）+ 8/8（mapping） |
| 4 | `powershell -NoProfile -ExecutionPolicy Bypass -File scripts/check_phase00_trace.ps1` | 仓库根 | **通过** | 17 / 17 |
| 5 | `git status --porcelain` | 仓库根 | 已记录 | 变更文件见 §4；无远程、未提交（AGENTS 未要求提交） |
| 6 | `git remote -v` | 仓库根 | 通过 | 输出为空（无远程） |

### 5.1 需求检查脚本覆盖的 10 组 29 项

| 组 | 项数 | 内容 |
| --- | --- | --- |
| 1.tables | 4 | 表格列数一致、代码围栏闭合、无 U+FFFD、无 TBD |
| 2.fr | 2 | FR 行唯一；总数 96 |
| 3.ac | 3 | AC 行 96；每条 FR 有 AC；无孤儿 AC |
| 4.fields | 5 | 优先级/平台/阶段取值合法；验收标准非空；业务规则非空 |
| 5.matrix | 5 | 矩阵行唯一、覆盖全部 FR、场景 token ⊆ S1~S18、阶段合法、用例可解析 |
| 6.scenario | 2 | 场景表 18 行；每行有覆盖用例 |
| 7.exceptions | 1 | E-01~E-32 齐全 |
| 8.cases | 3 | AC-SY 14 / AC-PLAT 10 / AC-NUM 6 齐全 |
| 9.boundary | 1 | PRD §6 与 PLAN §8 的 P0~P3 条目集合差集为空 |
| 10.terms | 3 | GLOSSARY 净资产口径正确；UI_UX_SPEC 21 行；无"19 个页面"残留 |

## 6. 未完成事项

| 序号 | 事项 | 原因 | 需要的条件 | 状态 |
| --- | --- | --- | --- | --- |
| 1 | PRD v1.2 冻结签字 | 需人工逐节复核 | 发起人签字（Q-23） | **OPEN（阻塞 PHASE-02）** |
| 2 | FR-12 子编号重整确认 | Agent 按"唯一编号可机械校验"原则重整 | 发起人确认（Q-24） | `FIXED-PENDING-CONFIRM` |
| 3 | UI_UX_SPEC 页面计数 21 确认 | 表格实际行数为 21 | 发起人确认（Q-25） | `FIXED-PENDING-CONFIRM` |
| 4 | DECISION_LOG 表格格式修复确认 | 纯格式修复，内容零变更 | 发起人确认（Q-26） | `FIXED-PENDING-CONFIRM` |
| 5 | Q-11 单设备多账号切换 | 属后续阶段决策 | PHASE-09 前 | 转入 PHASE-09 |
| 6 | Q-08/D-03 包名与发布者 | 发起人暂缓 | PHASE-06 前给出 | 转入 PHASE-06（硬门禁） |
| 7 | Q-21/Q-22 原始报告与 F-07/F-08 | 原件缺失 | 发起人提供原件 | 转入 PHASE-04 |

> 上述 1~4 为本阶段产物的**人工确认项**，不是"未完成开发"；5~7 为后续阶段门禁，未标记为"已修复"。

## 7. 已知问题

| 序号 | 问题 | 影响 | 临时规避 |
| --- | --- | --- | --- |
| 1 | 本机无 Flutter/Dart/Docker（T-01/T-02） | 无法运行任何代码类验证 | 本阶段为文档阶段，用脚本做可执行性检查；代码验证留给 PHASE-06 以后 |
| 2 | `check_consistency.ps1` 的 `5.refs` 会校验本单路径 | 本单缺失时该检查失败（实测 96/97） | 本单创建后复跑为 97/97（见 §5） |
| 3 | PRD 中 `FR-12-6`（服务器地址）无对应业务场景，矩阵场景列为 `—` | 统计口径上 S 覆盖率为 18/18，但该 P1 需求不挂场景 | 已在 §14 明确 `—` 仅允许用于 P1 且无用户场景项 |
| 4 | `check_phase01_requirements.py` 依赖固定列宽（7/8/4 列） | 后续阶段若改表结构需同步改脚本 | 脚本头部已注明判定规则，PHASE-02 变更时同步维护 |

## 8. 技术决策

| 序号 | 决策 | 原因 | 是否需要 ADR | 是否已登记 DECISION_LOG |
| --- | --- | --- | --- | --- |
| 1 | 不新增任何技术决策 | 本阶段只做需求确认，技术选型与协议均已冻结 | 否 | 否（无需） |
| 2 | 需求编号重整仅限 `FR-12` 子项字母→数字 | 使编号可通过 `FR-\d\d-\d` 机械校验；映射完整保留 | 否（文档规范） | 否，登记 Q-24 待确认 |

> 本阶段**没有**把任何建议写成已批准决策；所有新结论都标为 `Approved-Pending` 或 `FIXED-PENDING-CONFIRM`。

## 9. 偏离文档之处

| 文档条款 | 实际实现 | 原因 | 是否已更新文档 | 是否已获确认 |
| --- | --- | --- | --- | --- |
| 无 | 无 | — | — | — |

> 三处文档修正（GLOSSARY 净资产、UI_UX_SPEC 计数、DECISION_LOG 表格）属"文档优先"原则下的缺陷修复，不是对冻结结论的偏离：账务公式、页面清单、决策内容均未改变。已登记 Q-25/Q-26 并记 CHANGELOG。

## 10. 下一阶段建议

- 建议下一阶段：**PHASE-02 系统架构设计**（前置：PRD v1.2 人工签字，Q-23）。
- 开始前需要确认的事项：
  1. Q-23 PRD 冻结签字；
  2. Q-24/Q-25/Q-26 三处修正确认；
  3. 架构评审需直接引用本 PRD 的 `FR-XX-Y` 编号（§14 矩阵已给出模块归属）。
- 建议优先处理的风险：
  1. **R-01 同步冲突复杂度**：PRD §11.5 已把"F 级人工确认"写成产品行为，PHASE-02 需确认模块边界能承载冲突中心；
  2. **R-04 账务规则漏洞**：PHASE-08 必须用 PRD 附录 A 的 `AC-FR04/05/13-*` 作为引擎测试来源；
  3. **R-07 越阶段开发**：本阶段未写任何代码，PHASE-02 也应保持纯文档。

## 11. 自查清单

- [x] 只完成了本阶段范围内的任务（未开发页面、未写 Dart/FastAPI、未建库、未改同步算法）
- [x] 未引入未经确认的依赖
- [x] 已**实际运行**全部要求的检查命令（§5，含输出摘要）
- [x] 已更新 `PHASE_STATUS.md` 与 `CHANGELOG.md`
- [x] 未虚构任何测试结果或完成状态
- [x] 未把"移到后续阶段"标记为"已修复"
- [x] 文档与实现一致（本阶段无实现；文档间差异已逐项列出并修复）
- [x] 未配置/推送到任何远程仓库
- [x] 未提交密钥、令牌、`.env`、本地数据库文件
- [x] 本模板 §0 六项全部勾选

## 12. 审核意见（人工填写）

| 项 | 内容 |
| --- | --- |
| 审核人 | |
| 审核日期 | |
| 结论 | 通过 / 退回整改 / 拒绝 |
| 意见 | |
