# PHASE-00 原始审查报告与 R1 文档追溯映射（F_CLASS_MAPPING）

| 项目 | 内容 |
| --- | --- |
| 映射编号 | PHASE-00-TRACE-01 |
| 建立日期 | 2026-12-08 |
| 建立依据 | 用户《PHASE-00-R1 最终验收确认与阶段放行》§三.1～§三.6 |
| 原始报告状态 | **未归档（原件缺失）**，见 `ARCHIVE_INDEX.md` |
| R1 登记来源 | `management/remediation/C_AND_F_CLASS_TRIAGE.md` §5 |
| 结论摘要 | F 类 8 项中 **6 项编号直通可核**，**2 项（F-07/F-08）内容未知、保留待补**；无已证实的合并/拆分/重新分类；**不能声明"零丢失"**，只能声明"零已证实丢失 + 2 项待原件核对" |

---

## 1. 核对方法与证据边界

### 1.1 可用的对照物

| 对照物 | 性质 | 能证明什么 | 不能证明什么 |
| --- | --- | --- | --- |
| `management/PHASE00_REMEDIATION.md` | R1 整改记录 | B/E/D 类逐条修复与编号映射 | 审查报告原文措辞 |
| `management/remediation/C_AND_F_CLASS_TRIAGE.md` | R1 分级表 | C-01～C-33、F-01～F-06 的登记与落点 | 原始 F 类完整数量与 F-07/F-08 内容 |
| `docs/OPEN_QUESTIONS.md` §三 | v1.0 技术冲突 C-01～C-16 | R1 对技术冲突的处理留痕 | 审查报告 C 类原始条目 |
| `scripts/check_consistency.ps1` / `check_c_coverage.ps1` | 机械核对 | 已登记编号确实存在且未被删除 | 未登记编号的存在性 |
| 用户本轮指令 | 人工事实 | 原始 F 类为 **8 项** | 第 7/8 项的具体内容 |

### 1.2 缺失的证据

- 《Ledger PHASE-00 验收前审查报告》正文（工作区与 Git 全历史均无）。
- 原始 F-07/F-08 的标题、描述、目标阶段、风险等级。
- 原始 B/C/D/E 条目的逐字措辞（编号与数量由用户任务书提供）。

### 1.3 核对原则

1. **只写能证明的结论**：没有原文就不写"原文即如此"。
2. **不以相似项顶替**：不得把现有六项中的任意一项说成"其实就是 F-07"。
3. **不把"未登记"写成"已合并"**：合并需要原文对照，缺失时只能标"未核实"。
4. **保留编号位**：F-07/F-08 永久保留，原件到位后原位补齐，不重新编号。

## 2. 分类总账（用户给定数量 vs R1 登记）

| 类别 | 用户给定数量 | R1 登记数量 | 可核实 | 未核实 | 核对结论 |
| --- | --- | --- | --- | --- | --- |
| B（必须修改） | 31 | 31 | 31 | 0 | 完整：B-01～B-31 均有整改行，脚本逐条核对 |
| C（建议优化） | 33 | 33 | 33 | 0 | 完整：C-01～C-33 均有分级与落点 |
| D（待决策） | 11 | 11 | 11 | 0 | 完整：D-01～D-11 均登记；D-03 仍 OPEN 并挂 PHASE-06 硬门禁 |
| E（PHASE-01 阻塞） | 7 | 7 | 7 | 0 | 完整：E-01～E-07 全部关闭 |
| F（后续工作） | **8** | **6** | 6 | **2** | **不完整**：F-07/F-08 无登记、无内容，保留待补 |

> 合计：可核实 **88/90**（B31 + C33 + D11 + E7 + F6），未核实 **2/90**（F-07/F-08）。

## 3. F 类逐项映射

> **列说明**
> - "R1 登记内容"是 `C_AND_F_CLASS_TRIAGE.md` 的原文摘要，**不是原始审查报告的转录**。
> - "映射状态"取值：`MAPPED`（编号与主题一一对应）/ `UNMAPPED_PENDING_ORIGINAL`（原件缺失，内容未知）。

| 原始编号 | 原始标题（待原件核对） | R1 登记内容（非原件转录） | 目标阶段 | 负责人 | 映射状态 | 判定依据 |
| --- | --- | --- | --- | --- | --- | --- |
| F-01 | 待原件核对 | OpenAPI 骨架草案与 Apifox 导入约定（`docs/openapi-draft.yaml`，可选产物） | PHASE-04 | ARCH | **MAPPED** | 同编号、同主题、落点唯一 |
| F-02 | 待原件核对 | 共享夹具库扩充到 ≥ 20 组并纳入 CI 双向执行（`tests/fixtures/accounting/*.json`） | PHASE-08 / 14 | ARCH/BE | **MAPPED** | 同编号、同主题、落点唯一 |
| F-03 | 待原件核对 | `dependency_guard` 脚本（Dart + Python 双向，`scripts/check_deps.py` + CI job） | PHASE-06 | ARCH | **MAPPED** | 同编号、同主题、落点唯一 |
| F-04 | 待原件核对 | SQLCipher 可行性 PoC（Android + Windows），结论写 `writeups/phase-09/encryption_feasibility.md` | PHASE-09 | FE | **MAPPED** | 同编号、同主题、落点唯一；D-06 强制项 |
| F-05 | 待原件核对 | PostgreSQL 16 部署前验证（支持周期/兼容性/运维成本） | PHASE-18 | PM/BE | **MAPPED** | 同编号、同主题、落点唯一；D-01 强制项 |
| F-06 | 待原件核对 | 跨端派生值一致性测试套件（`tests/integration/cross_platform_derived_test.py`） | PHASE-17 | QA | **MAPPED** | 同编号、同主题、落点唯一 |
| **F-07** | **未知（原件缺失）** | **无对应登记** | **待定** | **PM** | **UNMAPPED_PENDING_ORIGINAL** | 原件缺失，禁止推断；保留编号位 |
| **F-08** | **未知（原件缺失）** | **无对应登记** | **待定** | **PM** | **UNMAPPED_PENDING_ORIGINAL** | 原件缺失，禁止推断；保留编号位 |

## 4. 合并 / 拆分 / 重新分类说明

| 类型 | 是否发生 | 说明 |
| --- | --- | --- |
| 合并（两个原始编号 → 一个登记） | **未发现** | F-01～F-06 每条都有独立编号与独立落点，没有"一条登记承载两个原始编号"的证据 |
| 拆分（一个原始编号 → 多条登记） | **未发现** | 六条登记均为单一工作项，未拆成子项 |
| 重新分类（F → C/B，或 C/B → F） | **未发现** | 六项均保持"后续阶段工作（非缺陷）"定位，未降级为 C 类待办，也未升级为 B 类必修 |
| F-07/F-08 去向 | **未知** | 原件缺失，**不能**判定为"被合并进 F-01～F-06"或"被遗漏"；两种可能都保留，直到原件核对 |

> 为什么不能写"已合并"：合并是可验证事实，需要原文的两个标题与一条登记内容的对应关系。当前只有数量差（8 − 6 = 2），数量差本身不能证明合并，也不能证明遗漏。

## 5. R1 六项落点核验（文档级）

| 编号 | 落点文件 | 具体锚点 | 核验结果 |
| --- | --- | --- | --- |
| F-01 | `prompts/04_API_SYNC_DESIGN.md` | T-04-12 产出 OpenAPI 骨架草案 | 通过 |
| F-02 | `prompts/08_ACCOUNTING_ENGINE.md` / `prompts/14_BACKEND_BUSINESS_API.md` | T-08-15（≥ 20 组夹具）/ T-14-16（共享夹具测试） | 通过 |
| F-03 | `prompts/06_PROJECT_SCAFFOLD.md` | T-06-9 编写 `check_deps.py` | 通过 |
| F-04 | `prompts/09_LOCAL_DATABASE.md` / `prompts/16_SECURITY_BACKUP_IMPORT_EXPORT.md` | T-09-19 加密可行性验证 / T-16-13 接入或延期结论 | 通过 |
| F-05 | `prompts/18_RELEASE_DEPLOYMENT.md` | T-18-9 PostgreSQL 16 部署前验证 | 通过 |
| F-06 | `prompts/17_INTEGRATION_TESTING.md` | T-17-4 跨端派生值一致性 | 通过 |

> 落点存在 ≠ 工作已完成。六项均为"未实施、已挂阶段"，不得计入 PHASE-00 完成度。

## 6. 丢失风险评估

| 项 | 结论 |
| --- | --- |
| 已证实丢失的原始问题 | **0 项** |
| 未核实的原始问题 | **2 项**（F-07、F-08） |
| 是否可以声明"没有任何原始问题丢失" | **不可以**。缺少原件时该声明不可验证，属于虚构 |
| 可以声明的准确结论 | 已登记的 88 项（B31/C33/D11/E7/F6）均可追溯到具体文档行；F-07/F-08 状态为"未核实"，已登记 Q-21/Q-22 跟踪 |
| 影响面 | F 类为后续工作而非缺陷；不影响 PHASE-01 的产品需求工作；最早 F 落点为 PHASE-04（F-01），故关闭门禁设为 **PHASE-04 启动前** |
| 风险等级 | **中**（范围遗漏风险，不是正确性风险） |

## 7. 关闭条件与责任人

| 条件 | 责任人 | 截止 |
| --- | --- | --- |
| 原件归档并记录 SHA-256 | 发起人提供 / Agent 登记 | PHASE-04 启动前 |
| F-07/F-08 内容映射（或判定 NOT_APPLICABLE 并说明理由） | ARCH + PM | PHASE-04 启动前 |
| 若发现新条目，补登目标阶段与负责人 | PM | 同上 |
| `scripts/check_phase00_trace.ps1` 与 `check_c_coverage.ps1` 通过 | Agent | 同上 |

## 8. 与 R1 文档的对照入口（原始审查 → R1 落点）

> 原始报告正文缺失，无法逐字比对；下表给出**按问题域**的对照入口，由 R1 文档中的编号行承担可核对证据。

| 原始问题域 | 涉及编号（用户给定） | R1 文档落点 | 可核对证据 |
| --- | --- | --- | --- |
| 净资产 / 账务不变量 | B-01、C-07 | `docs/ACCOUNTING_RULES.md` §0（INV-08 修正）、§2、§4、§7 | INV-08 段、R-RF-01～12 |
| 同步字段分级 / 冲突 | B-02、B-11、B-12、B-18、C-02 | `docs/SYNC_PROTOCOL.md` §6.2～§6.7 | F/S/W/M 表、T1～T9、6 状态机 |
| 版本与游标 | B-03、B-04、B-05、B-15、C-10、C-11 | `docs/SYNC_PROTOCOL.md` §2.1、§4.1、§14；`docs/DATABASE.md` §1 | `local_revision` / `sync_base_version` / `change_log.seq` |
| Outbox 折叠 / 恢复 | B-07、B-08、B-09、B-10、B-17、C-12 | `docs/SYNC_PROTOCOL.md` §3.1～§3.4、§9 | 折叠矩阵、`restore_epoch`、`base_payload` |
| 时间锚点 / DST | B-06、C-27 | `docs/DATABASE.md` §3.6；`docs/ACCOUNTING_RULES.md` §9；`docs/API_SPEC.md` §1.5 | 四字段 + T-01～T-05 |
| 匿名合并 / 设备 | B-16、C-05、C-33 | `docs/SYNC_PROTOCOL.md` §8、§11.5；`docs/PRD.md` FR-14 | 七步流程、A-01～A-07 |
| 数据库 / ER / 迁移 | B-22、B-23、B-29、B-30、C-14 | `docs/DATABASE.md` §1.3、§3、§4；`docs/ER_DIAGRAM.md` | 字段级 DDL、循环外键、16 表核对 |
| 工程 / 测试 / 数量口径 | B-19～B-21、B-24～B-28、B-31、E-07 | `docs/ARCHITECTURE.md`、`docs/TEST_PLAN.md`、`docs/PROJECT_PLAN.md`、`AGENTS.md` | workspace、逐包命令、21 页、数量口径 |
| PHASE-01 阻塞 | E-01～E-06（+E-07） | `docs/PRD.md` FR-10/12/13/14、§6；`docs/API_SPEC.md`；`docs/UI_UX_SPEC.md` | FR-13-1～12、设备三层职责、固定基址、不验证邮箱 |
| 决策登记 | D-01～D-11 | `management/DECISION_LOG.md` §二/§四 | 11 行决策 + 最终状态表 |
| 后续工作 | F-01～F-08 | `management/remediation/C_AND_F_CLASS_TRIAGE.md` §5；本文件 §3 | 6 项落点 + 2 项保留位 |

## 9. 变更记录

| 日期 | 变更 | 执行人 |
| --- | --- | --- |
| 2026-12-08 | 建立映射；确认 F-01～F-06 编号直通；F-07/F-08 标记 `UNMAPPED_PENDING_ORIGINAL` | Agent（依用户最终验收指令） |