# 变更日志（CHANGELOG）

格式参考 Keep a Changelog；阶段条目由执行 Agent 追加，**不得删改历史条目**。

---

## [Unreleased]

### 2026-12-08 · PHASE-01 产品需求确认与冻结（REVIEW_REQUIRED）

**启动**

- 发起人正式授权启动 PHASE-01（2026-12-08 20:10）；状态 `NOT_STARTED` → `IN_PROGRESS` → `REVIEW_REQUIRED`（Agent 不写 `COMPLETED`）。
- 启动前置检查 8 项全部通过：PHASE-00 `COMPLETED`、B 31/31 + E 7/7 已闭环、D-01~D-11 状态正确、D-03 保留 PHASE-06 硬门禁、PRD 为 R1 版、无阻塞 OPEN_QUESTIONS。

**新增**

- `management/handoffs/PHASE-01-HANDOFF.md`：按模板填写的阶段交接单（含前置检查、差异清单、修改文件、测试证据、未决项）。
- `scripts/check_phase01_requirements.py`：PHASE-01 可执行性检查（29 项 / 10 组：表格完整性、FR 唯一性、AC 覆盖、字段合法、矩阵完整、场景覆盖、E 类齐全、辅助用例集、边界一致、术语与页面计数）。
- PRD 新增 4 条需求（只增不删）：`FR-03-7` 保存防重复、`FR-06-5` 回收站入口、`FR-10-11` 退出登录数据归属、`FR-11-8` 导入重复处理。
- PRD 新增 §10 平台矩阵（A/B/C/D/E 五类 + `AC-PLAT-01~10`）、§11 离线与同步产品需求（`AC-SY-01~14`）、§12 数值与时间规范（`AC-NUM-01~06`）、§13 需求评审记录、§14 需求追踪矩阵、附录 A/B/C。
- `docs/OPEN_QUESTIONS.md` 新增 Q-23（PRD 冻结签字）、Q-24（FR-12 编号重整）、Q-25（UI_UX_SPEC 页面计数）、Q-26（DECISION_LOG 表格格式）；状态取值新增 `FIXED-PENDING-CONFIRM`。

**修改**

- `docs/PRD.md` v1.1 → **v1.2**：14 个功能域、**96 条原子需求**、**96 条 `AC-FRxx-y`**、场景 **S1~S18**、异常 **E-01~E-32**；每个 FR 补齐 12 项要素（说明/用户故事/前置/主流程/异常/规则/优先级/平台/阶段/验收标准）；`FR-12` 子编号由 `4a/4b/4c` 重整为 `4/5/6/7` 并保留映射（附录 B）。
- `docs/PROJECT_PLAN.md` v1.2 → **v1.3**：§7/§8 与 PRD §6 逐条一致（P0/P1/P2/P3 条目集合相同）；§14 页面表重写为 P01–P21（原 14 行且引用错误）；§19 阶段 01 验收标准更新为 S1–S18 / 96 条 / E-01~E-32。
- `docs/GLOSSARY.md`：修正"净资产"定义为 INV-08 带符号求和（原一处仍为 `Σ资产 − Σ负债应还`），删除重复条目；新增 待同步、冲突中心、需求编号、MVP 边界。
- `docs/UI_UX_SPEC.md`：§4 页面计数笔误 19 → 21（表格实际 P01–P21）。
- `management/DECISION_LOG.md`：§4.1 的"编号消歧"说明段移至表后，恢复 D-04~D-11 表格渲染；**决策内容零变更**。
- `management/PHASE_STATUS.md` v2.1 → **v2.2**：PHASE-01 启动与交付、新增 §5 PHASE-01 详情、§3 新增 Q-23~Q-26、历史 5 条。
- `scripts/check_phase00_trace.ps1`：第 9 项断言由"PHASE-01 必须保持 `NOT_STARTED`"改为"PHASE-01 只能是 `IN_PROGRESS`/`REVIEW_REQUIRED`（不得由 Agent 置 `COMPLETED`）"——原断言是 PHASE-00 时代门禁，在发起人授权启动后必然为假；语义由"不得自动启动"保留。

**验证（真实运行）**

- `python scripts/check_phase01_requirements.py` → **29 / 29 通过**（`ALL CHECKS PASSED`）。
- `powershell -NoProfile -ExecutionPolicy Bypass -File scripts/check_consistency.ps1` → **97 / 97 通过**。
- `scripts/check_c_coverage.ps1` → C 33/33；F 8/8（triage）+ 8/8（mapping）。
- `scripts/check_phase00_trace.ps1` → 17 / 17。
- `git remote -v` 为空；未新增/修改任何 `client/`、`backend/`、`deploy/` 代码或配置。

**未决（不阻塞 PHASE-01 交付，阻塞后续阶段）**

- Q-23 PRD v1.2 冻结签字 —— **PHASE-02 门禁**。
- Q-24/Q-25/Q-26 三处文档修正确认 —— 已按"文档优先"修正，待发起人确认。
- Q-08/D-03（PHASE-06 硬门禁）、Q-11（09）、Q-12（18）、Q-21/Q-22（04 前）状态不变。

**边界声明**

- 本阶段未开发 Flutter 页面、未写 Dart/FastAPI 业务代码、未建数据库、未修改同步协议/账务规则/数据库模型/技术选型、未执行 PHASE-02。

---

### 2026-12-08 · PHASE-00 最终验收（PHASE-00-FA-01）

**验收**

- 发起人书面决定：**PHASE-00 → `COMPLETED`**；PHASE-01 保持 `NOT_STARTED`，由发起人另行启动。
- 结论与证据：`management/PHASE00_FINAL_ACCEPTANCE.md`；授权：`management/DECISION_LOG.md` DL-18。
- D-01～D-11 复核：10 项确认，D-03 暂缓并维持 **PHASE-06 硬门禁**（DL-21）。

**新增**

- `management/reviews/phase-00/ARCHIVE_INDEX.md`：原始审查报告归档索引；登记原件 `MISSING`，禁止伪造。
- `management/reviews/phase-00/F_CLASS_MAPPING.md`：原始 F-01～F-08 与 R1 六项登记的逐条映射、合并/拆分说明、丢失风险评估。
- `management/PHASE00_FINAL_ACCEPTANCE.md`：最终验收确认与 PHASE-01 前置条件。
- `management/HANDOFF_PHASE00.md`：按 `HANDOFF_TEMPLATE.md` 填写的 PHASE-00 交接单。
- `scripts/check_phase00_trace.ps1`：追溯检查（17 项：归档、F 映射、决策、Q-21/Q-22、阶段状态、D-03 门禁）。

**修改**

- `management/PHASE_STATUS.md`：PHASE-00 → `COMPLETED`；PHASE-01 前置标注"已满足"；补交付清单、97/97 计数、历史与 Q-21/Q-22。
- `management/DECISION_LOG.md`：新增 §四 DL-18～DL-21 与 D-01～D-11 最终状态表。
- `docs/OPEN_QUESTIONS.md`：v2.1；新增 Q-21/Q-22；Q-08 明确"暂缓 + PHASE-06 硬门禁"；更新人工确认清单。
- `docs/ACCOUNTING_RULES.md`：v2.1；新增 R-RF-11（退款不计收入）、R-RF-12（原交易日期不可变）；§7.3 补充说明；INV-08 的 `counted` 补 `CNY/2` 币种守卫。**INV-08 公式未变**。
- `management/remediation/C_AND_F_CLASS_TRIAGE.md`：F 类口径 6 → 8；F-07/F-08 保留位（`UNMAPPED_PENDING_ORIGINAL`）。
- `management/PHASE00_REMEDIATION.md`：追加验收后记（F 类差集不得解释为已合并）。
- `management/INITIALIZATION_CHECK.md`：计数笔误 95 → 97；字段组 19 → 21；追加归档说明。
- `management/INITIALIZATION_REPORT_R1.md`：追加验收后记，正文保留历史状态。
- `README.md` / `docs/PROJECT_PLAN.md` / `prompts/00_PROJECT_INIT.md`：阶段状态与门禁同步为 COMPLETED。
- `scripts/check_c_coverage.ps1`：F 覆盖 6 → 8，同时核对 triage 与 mapping。

**未决（不阻塞 PHASE-01）**

- Q-21 原始审查报告归档、Q-22 原始 F-07/F-08 内容核对：**PHASE-04 启动前**关闭。
- D-03：**PHASE-06 正式建工程前**由发起人给出。

**验证**

- `scripts/check_consistency.ps1` → **97 / 97 通过**。
- `scripts/check_c_coverage.ps1` → **C 33/33；F 8/8（triage）+ 8/8（mapping）**。
- `scripts/check_phase00_trace.ps1` → **17 / 17 通过**。
- `git remote -v` 为空；无业务代码新增。

---

### 2026-12-08 · PHASE-00-R1 整改轮（针对独立审查 B/E/C/D 类问题）

**新增**

- `scripts/check_consistency.ps1`：97 项机械一致性检查（文件数、阶段一致、提示词结构、交叉引用、字段一致、不变量与状态机、遗留清理、测试命令、数量、Git 卫生）。
- `scripts/check_c_coverage.ps1`：C-01~C-33 与 F-01~F-06 覆盖检查。
- `.gitignore`：排除密钥、`.env`、本地数据库、构建产物、导出/备份文件。
- `management/PHASE00_REMEDIATION.md`：B-01~B-31、E-01~E-07、D-01~D-11 逐条整改记录。
- `management/INITIALIZATION_REPORT_R1.md`：R1 整改总报告。
- `management/remediation/C_AND_F_CLASS_TRIAGE.md`：C/F 类分级与落点（A/B/C 三级 + F 类登记）。
- `management/remediation/check_output_r1.md`：机械检查原始输出。

**修改（重大）**

- `docs/SYNC_PROTOCOL.md` v1.0 → **v2.0**：双版本计数器（`local_revision`/`sync_base_version`/`version`）、`change_log.seq` 唯一游标、Outbox 折叠矩阵与 `restore_epoch`、`base_payload` 三向合并、F/S/W/M 字段分级、T1~T9 决策表、6 状态机、五类完整报文、匿名合并、设备撤销保护、`SY-T1~SY-T22`、已移除项表。
- `docs/ACCOUNTING_RULES.md` v1.0 → **v2.0**：**修正 INV-08 净资产公式**、新增 INV-09/INV-10/INV-11、本地日期锚点、DST gap/fold、单币种强制、双端实现与共享夹具规范。
- `docs/DATABASE.md` v1.0 → **v2.0**：服务端 12 表逐字段、客户端 9 表字段级 DDL、`server_updated_at`、时间锚点四字段、`currency`/`currency_scale`、循环外键与手续费一致性、Windows `%LOCALAPPDATA%`、WAL 安全备份、加密真实边界。
- `docs/PRD.md` v1.0 → **v1.1**：新增 FR-13 信用卡还款、FR-14 匿名合并、FR-10-8~10 设备管理；FR-12 增加实现阶段列；MVP/P1 边界唯一权威化。
- `docs/API_SPEC.md` v1.0 → **v1.1**：时间锚点四字段、错误码扩充至 30+、`GET /devices` 与 `DELETE /devices/{id}`、同步报文摘要对齐 v2.0、resolve 完整定义。
- `docs/ER_DIAGRAM.md` v1.0 → **v2.0**：逐字段对齐 DATABASE，修正客户端 ER 错误基数，新增字段级核对清单。
- `docs/ARCHITECTURE.md` v1.0 → **v1.1**：P-02 修正为"规则文档单一 + 双端实现"、pub workspace 结构、测试目录与命令、CI 五个 job。
- `docs/PROJECT_PLAN.md` v1.0 → **v1.1**：最低版本（Android 10+ / Win10 22H2+）、D-01~D-11 决策、依赖审批表、21 页口径、PHASE-09 依赖补 PHASE-07、门禁表、风险登记扩展。
- `docs/UI_UX_SPEC.md` / `docs/UI_COMPONENTS.md` v1.0 → **v1.1**：页面清单统一为 **21 页（P01–P21）/ 9 核心页**、新增还款页与设备管理页、新组件（DeviceTile/RepaymentForm/MergeProgressView/ProgressBanner）、新增文案（设备被移除、导出隐私、时区变更、DST 顺延）。
- `docs/SECURITY.md` v1.0 → **v1.1**：并发刷新单飞、认证 §2.2 补充、WAL 安全备份、D-06 加密真实边界与残余风险、SEC-15~SEC-19。
- `docs/TEST_PLAN.md` v1.0 → **v1.1**：测试目录与逐包命令（消除 `dart test packages/...` 必失败命令）、禁止交叉执行、跨端一致性、兼容性矩阵（D-10）、发布清单扩展。
- `docs/OPEN_QUESTIONS.md` v1.0 → **v2.0**：已决项移出待决列表（Q-01~Q-10 除 Q-08 全部 DECIDED）、新增 Q-11~Q-20、冲突留痕扩展至 C-16。
- `docs/GLOSSARY.md` v1.1：新增 12 个术语（本地日期锚点、服务端版本、本地修订、同步基线、服务端更新时间、变更序号、三向合并、折叠、恢复纪元、F 级字段、派生值、匿名本地用户、还款）。
- `docs/decisions/ADR-001-TECH-STACK.md` v1.1：状态 **Proposed → Accepted**（D-01）；补充部署前验证要求与 D-04/D-05/D-08/D-09 决策。
- `AGENTS.md` v2.0：新增 §0 六步开场动作、A-10/A-11 原则、§8 同步规范、§13.2 阶段状态机、§15 违反处理；§7 账务规范补充 INV-08 与手续费一致性。
- `README.md` v1.1：数量口径、阅读顺序、目录结构更新。
- `prompts/00`~`prompts/18` v2.0：19 份统一 17 段结构重写（§0 开卷确认 + 14 个必备小节 + 表头），每份含必读文档表、测试命令、人工确认、失败处理、交接要求。
- `management/PHASE_STATUS.md` v2.0：19 阶段表、PHASE-00 详情与历史、环境事实。
- `management/PHASE_DEPENDENCIES.md` v2.0：PHASE-09 依赖补 07；新增 §6 设备管理职责划分、§7 同步与设备交叉依赖。
- `management/DECISION_LOG.md` v2.0：DL-00~DL-17 + D-01~D-11 正式登记。
- `management/HANDOFF_TEMPLATE.md` v2.0：新增 §0 开卷确认、§12 人工审核意见、自查项扩展。
- `management/INITIALIZATION_CHECK.md` v2.0：R1 真实检查结果（含迭代修复记录与未覆盖项声明）。

**删除**

- `backend/migrations/`（含 `.gitkeep`）：与 `backend/alembic/` 重复，统一为后者（B-23）。

**决策**

- D-01~D-11 全部登记（见 `management/DECISION_LOG.md`）。
- DL-13~DL-17：版本计数器拆分、`change_log.seq` 游标、冲突同步模型、迁移目录统一、Windows 数据路径。
- INV-08 改为"对计入净资产的未删除账户带符号求和"。
- 退款计入退款自身日期所属月份。
- MVP 不提供服务器地址配置（编译期内置）。
- MVP 注册不验证邮箱。

**验证**

- `powershell -NoProfile -ExecutionPolicy Bypass -File scripts/check_consistency.ps1` → **97 / 97 通过**。
- `powershell -NoProfile -ExecutionPolicy Bypass -File scripts/check_c_coverage.ps1` → **C 33/33、F 6/6 全覆盖**。
- `git remote -v` 为空；`git ls-files` 无敏感文件。

**仍未验证（诚实声明）**

- Dart/Python 代码测试（本轮无代码）、PostgreSQL DDL 实际执行（本机无 Docker）、SQLite 索引实测（无 Flutter/SQLite CLI）、Flutter 渲染与 golden（无 SDK）、Windows SQLCipher 可行性（PHASE-09）、PG 16 支持周期（PHASE-18）。

---

### 2026-12-08 · PHASE-00 项目管理初始化

**新增**

- 工程管理骨架：`docs/`、`prompts/`、`management/`、`client/`、`backend/`、`deploy/`、`tests/`、`writeups/`。
- 根文件：`AGENTS.md`、`README.md`。
- 设计文档 15 份：PROJECT_PLAN、PRD、ARCHITECTURE、DATABASE、ACCOUNTING_RULES、API_SPEC、SYNC_PROTOCOL、UI_UX_SPEC、UI_COMPONENTS、SECURITY、TEST_PLAN、ER_DIAGRAM、OPEN_QUESTIONS、GLOSSARY、ADR-001。
- 阶段提示词 19 份：`prompts/00_PROJECT_INIT.md` ~ `prompts/18_RELEASE_DEPLOYMENT.md`。
- 项目台账 5 份：PHASE_STATUS、PHASE_DEPENDENCIES、CHANGELOG、HANDOFF_TEMPLATE、DECISION_LOG。

**决策**

- 记账金额统一为整数最小单位（分），余额为派生值。
- 同步采用 Outbox + 增量游标 + 幂等键 + 版本检测 + 冲突留痕。
- 客户端数据与云端数据物理隔离。
- 主数据库建议 PostgreSQL 16（状态 Proposed）。

**未包含**

- 任何 Flutter 业务代码、FastAPI 业务接口、数据库实例、服务启动。

---

## 记录规范

每条条目必须包含：日期、阶段编号、变更类型（新增/修改/修复/删除/决策/验证）、影响的文件、**真实运行的测试证据**。
不得写入未实际运行的测试结果；不得删除历史条目。