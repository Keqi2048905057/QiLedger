# PHASE-00 最终验收确认（PHASE00_FINAL_ACCEPTANCE）

| 项目 | 内容 |
| --- | --- |
| 验收编号 | PHASE-00-FA-01 |
| 验收对象 | PHASE-00 项目管理初始化（含 PHASE-00-R1 整改轮） |
| 验收依据 | 发起人 2026-12-08《PHASE-00-R1 最终验收确认与阶段放行》；`management/INITIALIZATION_REPORT_R1.md` |
| 验收人 | 发起人（用户） |
| 验收日期 | 2026-12-08 |
| 验收结论 | **通过**，PHASE-00 = `COMPLETED` |
| 阶段放行 | PHASE-01 保持 `NOT_STARTED`，由发起人另行启动 |
| 本轮边界 | 未执行 PHASE-01；未编写产品需求；未修改业务代码；未启动任何服务 |

---

## 1. 验收结论

1. PHASE-00 的 31 项 B 类必修、7 项 E 类阻塞、33 项 C 类建议、11 项 D 类决策均已登记并落到文档；机械检查 **97/97** 通过。
2. 用户本轮确认的 D-01～D-11 已逐项复核：**10 项确认，D-03 暂缓**。
3. 账务规则确认项与 `docs/ACCOUNTING_RULES.md` 一致；本轮只补两条显式规则（R-RF-11/R-RF-12），**未修改 INV-08 或任何公式**。
4. F 类追溯：原始 8 项中 6 项编号直通、落点已核验；F-07/F-08 因原件未归档保留为待补，登记 Q-21/Q-22，不阻塞 PHASE-01。
5. 因此，按发起人书面决定：**PHASE-00 → `COMPLETED`**；PHASE-01 的前置条件已满足，但**不自动启动**。

> 本文件是 PHASE-00 状态变为 `COMPLETED` 的授权与证据记录。历史报告（`INITIALIZATION_REPORT_R1.md`、`INITIALIZATION_CHECK.md`）保留原貌，不回改结论。

## 2. 决策记录清单

### 2.1 D-01～D-11 最终状态

| ID | 决策 | 最终状态 | 落地位置 |
| --- | --- | --- | --- |
| D-01 | PostgreSQL 16 作为设计基线 | **已确认** | `docs/decisions/ADR-001-TECH-STACK.md`、`docs/DATABASE.md`、`docs/PROJECT_PLAN.md` §9/§17 |
| D-02 | 财务关键字段冲突必须人工确认，禁止自动 LWW | **已确认** | `docs/SYNC_PROTOCOL.md` §6.2（F/S/W/M 分级）、`AGENTS.md` §8.4 |
| D-03 | 包名与发布者 | **暂缓（OPEN）** | `docs/OPEN_QUESTIONS.md` Q-08；**PHASE-06 硬门禁** |
| D-04 | 规则文档单一 + Dart/Python 双实现 + 共享 JSON 夹具 | **已确认** | `docs/ACCOUNTING_RULES.md` §12、`docs/ARCHITECTURE.md` §4.3 |
| D-05 | 本地日期锚点 | **已确认** | `docs/DATABASE.md` §3.6、`docs/ACCOUNTING_RULES.md` §9 |
| D-06 | 本地数据库加密纳入 P1；PHASE-09 真实跨平台验证 | **已确认** | `docs/SECURITY.md` §5、`prompts/09_LOCAL_DATABASE.md` T-09-19 |
| D-07 | 加密备份纳入 P1；MVP 明示普通备份风险 | **已确认** | `docs/PRD.md` FR-11-6/7、`docs/SECURITY.md` §8 |
| D-08 | Windows 首发 ZIP，MSIX 后续 | **已确认** | `docs/DATABASE.md` §7.3、`prompts/18_RELEASE_DEPLOYMENT.md` |
| D-09 | 采用成熟 IANA 时区库 | **已确认** | `docs/PROJECT_PLAN.md` §9.1、`docs/ACCOUNTING_RULES.md` §9.2 |
| D-10 | Android 10+ / Windows 10 22H2 / Windows 11（暂定） | **已确认（暂定基线）** | `docs/PROJECT_PLAN.md` §5.1、`docs/TEST_PLAN.md` §9.2 |
| D-11 | 设备管理页面并入 07；设备 API 与会话管理并入 13～15 | **已确认** | `management/PHASE_DEPENDENCIES.md` §6、`docs/PRD.md` FR-10-8~10 |

**统计**：已确认 **10** 项；暂缓 **1** 项（D-03）。

### 2.2 本轮新增决策登记

| ID | 主题 | 结论 |
| --- | --- | --- |
| DL-18 | PHASE-00 最终验收与阶段放行 | 通过；PHASE-00 → `COMPLETED`；PHASE-01 保持 `NOT_STARTED` |
| DL-19 | 账务口径最终确认 | INV-08 公式、符号语义、MVP 单币种、退款月份与"负向支出、不计收入、保留原日期" |
| DL-20 | F 类追溯与原件归档 | 6 项直通；F-07/F-08 保留待补；禁止伪造原件 |
| DL-21 | D-03 硬门禁维持 | PHASE-06 正式建工程前必须给出包名与发布者 |

> 全部记录见 `management/DECISION_LOG.md` §四。

## 3. 账务规则确认与核对

| 用户确认项 | 文档位置 | 核对结果 |
| --- | --- | --- |
| `NetWorth = SUM(balance_minor) WHERE include_in_net_worth = true` | `docs/ACCOUNTING_RULES.md` §0 INV-08 | **一致**：带符号直接求和，`counted` 含 `deleted_at IS NULL AND include_in_net_worth = true` |
| 资产正数、负债负数的统一余额语义 | 同上 §2 | **一致**：净资产贡献统一为 `+balance`，负债正余额（多还）不被截断 |
| MVP 单币种 CNY，禁止未授权多币种账户进入资产求和 | 同上 §1.3、§0 INV-08 | **一致**：仅 `CNY` + `currency_scale=2`；INV-08 的 `counted` 已加币种条件，非 CNY 账户必须拒绝或隔离，禁止静默混币求和 |
| 退款计入退款实际发生月份 | 同上 §7.3 | **一致**：按 `occurred_local_date` 归属，不回溯原月 |
| 退款作为原消费分类的负向支出调整，不作为普通收入 | 同上 §7.1 + **新增 R-RF-11** | **一致**：收入只统计 `kind='income'`；退款只冲减支出 |
| 退款必须关联原交易，保留原交易日期，不得自动修改历史月份 | 同上 R-RF-01/R-RF-05 + **新增 R-RF-12** | **一致**：`related_transaction_id` 必填；原交易日期/金额/分类不可变 |

**结论**：无公式变更；v2.1 仅把已批准口径显式成条（R-RF-11/R-RF-12），并在 INV-08 的 `counted` 集合补上 `CNY/2` 币种守卫（对应"禁止未授权多币种账户进入资产求和"）。该补充记入 DL-19。

> 说明：`R-RF-11` 与 `R-RF-12` 属于"文档显式化"，不是新设计。若后续评审认为不需要独立编号，可在 PHASE-08 规则冻结时合并表述，但语义不得改变。

## 4. F 类追溯结果

### 4.1 分类总账

| 类别 | 用户给定 | R1 登记 | 可核实 | 未核实 | 结论 |
| --- | --- | --- | --- | --- | --- |
| B | 31 | 31 | 31 | 0 | 完整 |
| C | 33 | 33 | 33 | 0 | 完整 |
| D | 11 | 11 | 11 | 0 | 完整（D-03 OPEN） |
| E | 7 | 7 | 7 | 0 | 完整 |
| F | **8** | **6** | 6 | **2** | **F-07/F-08 待原件** |

### 4.2 F 类映射摘要

| 原始编号 | R1 登记 | 目标阶段 | 状态 |
| --- | --- | --- | --- |
| F-01 | OpenAPI 骨架草案与 Apifox 导入约定 | PHASE-04 | MAPPED |
| F-02 | 共享夹具 ≥ 20 组 + CI 双向执行 | PHASE-08 / 14 | MAPPED |
| F-03 | `dependency_guard`（`check_deps.py`） | PHASE-06 | MAPPED |
| F-04 | SQLCipher 可行性 PoC | PHASE-09 | MAPPED |
| F-05 | PostgreSQL 16 部署前验证 | PHASE-18 | MAPPED |
| F-06 | 跨端派生值一致性测试套件 | PHASE-17 | MAPPED |
| F-07 | 无登记（原件缺失） | 待定 | **UNMAPPED_PENDING_ORIGINAL** |
| F-08 | 无登记（原件缺失） | 待定 | **UNMAPPED_PENDING_ORIGINAL** |

### 4.3 合并 / 拆分 / 重新分类

- **合并：0 项**。F-01～F-06 每条独立编号、独立落点。
- **拆分：0 项**。无一条被拆成多个子项。
- **重新分类：0 项**。六项均保持"后续工作"，未降级为 C、未升级为 B。
- **F-07/F-08：未核实**。数量差不足以证明合并或遗漏；不写"已合并"。

### 4.4 丢失结论

- 已证实丢失：**0 项**。
- 未核实：**2 项**（F-07/F-08）。
- 准确表述：**"零已证实丢失 + 2 项待原件核对"**；**不声明"没有任何原始问题丢失"**，因为该声明在当前证据下不可验证。
- 跟踪：`docs/OPEN_QUESTIONS.md` Q-21、Q-22；截止 **PHASE-04 启动前**。
- 归档：`management/reviews/phase-00/ARCHIVE_INDEX.md` 已登记原件 `MISSING`，未伪造任何替代文件。

## 5. 文件修改清单

### 5.1 新增

| 文件 | 说明 |
| --- | --- |
| `management/reviews/phase-00/ARCHIVE_INDEX.md` | 原始审查报告归档索引；登记原件缺失与接收规范 |
| `management/reviews/phase-00/F_CLASS_MAPPING.md` | F-01～F-08 映射、合并/拆分说明、丢失风险评估 |
| `management/PHASE00_FINAL_ACCEPTANCE.md` | 本文件：最终验收确认 |
| `management/HANDOFF_PHASE00.md` | 按模板填写的 PHASE-00 交接单 |
| `scripts/check_phase00_trace.ps1` | 追溯机械检查（17 项） |

### 5.2 修改

| 文件 | 变更 |
| --- | --- |
| `management/PHASE_STATUS.md` | PHASE-00 → `COMPLETED`；PHASE-01 保持 `NOT_STARTED` 并标注前置已满足；补交付、计数、历史、Q-21/Q-22 |
| `management/DECISION_LOG.md` | 新增 §四：DL-18～DL-21、D-01～D-11 最终状态表 |
| `docs/OPEN_QUESTIONS.md` | v2.1；新增 Q-21/Q-22；更新 Q-08、人工确认清单、历史去向 |
| `docs/ACCOUNTING_RULES.md` | v2.1；新增 R-RF-11/R-RF-12；§7.3 退款非收入说明 |
| `management/remediation/C_AND_F_CLASS_TRIAGE.md` | F 类口径 6 → 8；补 F-07/F-08 保留位与说明 |
| `management/PHASE00_REMEDIATION.md` | 追加验收后记（F 类差集，不解释为已合并） |
| `management/INITIALIZATION_CHECK.md` | 计数笔误修正 95 → 97；补组项 21；追加归档说明 |
| `management/INITIALIZATION_REPORT_R1.md` | 追加验收后记（保留历史状态） |
| `management/CHANGELOG.md` | 追加最终验收条目 |
| `README.md` | 当前阶段改为 COMPLETED；下一步等待启动 PHASE-01；目录树补归档 |
| `docs/PROJECT_PLAN.md` | 文档状态改为"已通过最终验收（基线冻结）"；§18 阶段 01 门禁改为 `COMPLETED` |
| `prompts/00_PROJECT_INIT.md` | 当前状态改为 COMPLETED |
| `scripts/check_c_coverage.ps1` | F 覆盖 6 → 8；同时核对 triage 与 mapping |

## 6. 复验结果

> 以下为 2026-12-08 实际运行输出摘要，命令与结果一致才记为通过。

| # | 命令 | 结果 | 证据 |
| --- | --- | --- | --- |
| 1 | `powershell -NoProfile -ExecutionPolicy Bypass -File scripts/check_consistency.ps1 -OutputPath management/remediation/check_output_r1.md` | **97 / 97 通过** | `management/remediation/check_output_r1.md` |
| 2 | `powershell -NoProfile -ExecutionPolicy Bypass -File scripts/check_c_coverage.ps1` | **C 33/33；F 8/8（triage）+ 8/8（mapping）** | 命令输出 |
| 3 | `powershell -NoProfile -ExecutionPolicy Bypass -File scripts/check_phase00_trace.ps1` | **17 / 17 通过** | 命令输出 |
| 4 | `git remote -v` | 空（无远程） | 命令输出 |
| 5 | U+FFFD 扫描（脚本 `2.integrity` 组） | 0 处 | 检查输出 |
| 6 | 交叉引用（脚本 `5.refs` 组） | 无悬空 | 检查输出 |

**未验证事项（如实声明）**：Dart/Python 代码测试、PostgreSQL DDL 执行、SQLite 索引实测、Flutter 渲染、Windows SQLCipher 可行性、PG 16 支持周期。上述均无代码/环境，按阶段归属 PHASE-06 以后，不计入本次验收"通过"。

## 7. PHASE-01 的前置条件

| # | 条件 | 状态 | 证据 |
| --- | --- | --- | --- |
| 1 | PHASE-00 在 `PHASE_STATUS.md` 中为 `COMPLETED` | **满足** | `management/PHASE_STATUS.md` §0 |
| 2 | 15 份设计文档 + 19 份提示词 + 台账齐全 | **满足** | 机械检查 97/97 |
| 3 | B/E 类无未修复项 | **满足** | 97/97；B 31/31、E 7/7 |
| 4 | D-01～D-11 已登记，D-03 有明确门禁 | **满足** | `management/DECISION_LOG.md` §二/§四 |
| 5 | PRD 基线存在且可评审 | **满足** | `docs/PRD.md` v1.1（PHASE-01 将升 v1.2） |
| 6 | 账务规则与同步协议可作为需求约束 | **满足** | `docs/ACCOUNTING_RULES.md` v2.1、`docs/SYNC_PROTOCOL.md` v2.0 |
| 7 | 无阻塞 PHASE-01 的 OPEN_QUESTIONS | **满足** | Q-21/Q-22 截止 PHASE-04；Q-11/12/15~20 均属后续阶段 |
| 8 | 发起人明确启动指令 | **未发出（按本轮要求保持）** | 本文件 §9 |

**结论**：PHASE-01 的前置条件已满足；但按用户"严格停止"要求，**本轮不启动 PHASE-01**，等待发起人明确指令。

## 8. 附带条件与遗留事项

| 事项 | 性质 | 截止 | 跟踪 |
| --- | --- | --- | --- |
| 原始审查报告归档（含 F-07/F-08 内容） | 追溯完整性 | PHASE-04 启动前 | Q-21 / Q-22 |
| D-03 包名与发布者 | 工程硬门禁 | PHASE-06 正式建工程前 | Q-08 / DL-21 |
| Q-11 单设备多账号 | 设计决策 | PHASE-09 前 | OPEN_QUESTIONS |
| Q-12 官方 API 域名 | 部署决策 | PHASE-18 前 | OPEN_QUESTIONS |
| Q-15～Q-18、Q-19/Q-20 | 技术/兼容性决策 | 各自阶段前 | OPEN_QUESTIONS |
| Flutter/Docker 未安装（T-01/T-02） | 环境限制 | PHASE-06 / 13 | PHASE_STATUS §3 |

## 9. 停止声明

1. 本轮**未执行** PHASE-01：未编写产品需求、未创建 `docs/USE_CASES.md`、未修改 PRD 需求条目。
2. 本轮**未修改**任何业务代码、未创建工程依赖文件、未启动数据库或后端服务。
3. 本轮**未重新设计**账务或同步：INV-08、F/S/W/M 分级、三向合并、冲突状态机均保持 R1 冻结内容；仅按用户确认补两条退款显式规则（R-RF-11/R-RF-12），已记录 DL-19。
4. 本轮**未伪造**原始审查报告：归档索引明确标记 `MISSING`，F-07/F-08 明确标记未核实。
5. 后续动作：等待发起人发出 PHASE-01 启动指令。

## 10. 签署

| 项 | 内容 |
| --- | --- |
| 验收人 | 发起人（用户） |
| 验收日期 | 2026-12-08 |
| 验收结论 | **通过** |
| 阶段状态写入 | PHASE-00 = `COMPLETED`（依 DL-18 授权） |
| 下一阶段 | PHASE-01 = `NOT_STARTED`（等待人工启动） |