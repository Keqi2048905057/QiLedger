# 变更日志（CHANGELOG）

格式参考 Keep a Changelog；阶段条目由执行 Agent 追加，**不得删改历史条目**。

---

## [Unreleased]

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