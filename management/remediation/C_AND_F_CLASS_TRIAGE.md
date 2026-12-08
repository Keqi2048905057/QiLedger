# C 类建议优化与 F 类后续工作分级表（PHASE-00-R1）

| 项目 | 内容 |
| --- | --- |
| 适用范围 | 审查报告 C-01 ~ C-33（建议优化）与 F 类（后续阶段工作，原始 **8 项**；R1 已登记 6 项，F-07/F-08 为原件缺失保留位） |
| 分级定义 | **A** = 必须在 PHASE-00-R1 整改时同步解决；**B** = 必须在指定开发阶段之前解决；**C** = 可纳入 P1/P2 产品待办 |
| 原则 | 影响**架构一致性、账务安全、同步正确性、阶段可执行性**的优先提升等级；其余不得删除或忽略，必须写清目标阶段与负责人 |
| 负责人约定 | `ARCH` = 架构负责人（PHASE-02/03/04 执行 Agent）；`BE` = 后端负责人（PHASE-13/14）；`FE` = 客户端负责人（PHASE-07~12）；`SYNC` = 同步负责人（PHASE-15）；`QA` = 测试负责人（PHASE-17）；`PM` = 项目发起人 |
| 更新时间 | 2026-12-08 |

> **说明**：v1.0 的 C-01 ~ C-06 是项目自建的"技术冲突"编号（记在 `OPEN_QUESTIONS.md` §三），与审查报告的 C-01 ~ C-33 **不是同一套编号**。本表统一使用审查报告的编号空间，并在"v1.0 关联"列标注与自建编号的对应关系。

---

## 1. 分级汇总

| 等级 | 数量 | 含义 |
| --- | --- | --- |
| A（本轮必须解决） | **12** | 已在 PHASE-00-R1 整改中落地 |
| B（指定阶段前解决） | **17** | 已登记门禁，绑定到具体阶段 |
| C（P1/P2 待办） | **4** | 已登记产品待办，不阻塞 |
| F（后续阶段工作） | **8** | 非缺陷；6 项已登记内容，2 项（F-07/F-08）因原件缺失仅保留编号位，见 `management/reviews/phase-00/F_CLASS_MAPPING.md` |

---

## 2. A 级：本轮已同步解决（12 项）

| ID | 建议内容 | 风险 | 本轮落地方式 | 落地位置 | 验证 |
| --- | --- | --- | --- | --- | --- |
| C-01 | 明确"账务规则唯一来源"的表述（文档唯一 vs 代码唯一） | 高：原 P-02 与"服务端必须独立校验"直接矛盾 | 改为"**规则文档单一 + Dart/Python 双实现 + 共享 JSON 夹具 + 跨端一致性检查**"（D-04） | ARCHITECTURE §1 P-02 / §4.3；AGENTS §3 A-02；ACCOUNTING_RULES §12 | `check_consistency` 检查 INV 与夹具说明 |
| C-02 | 派生字段（`refunded_minor`、余额、统计）不得作为合并依据 | 高：派生值参与合并会造成静默错账 | 新增 **M 级（派生/不可合并依据）** 字段分类；`refunded_minor` 由服务端重算 | SYNC_PROTOCOL §6.2 M 级 / §6.4 M-03；AGENTS §3 A-10；API_SPEC §3.3 注释 | 字段一致性检查 |
| C-03 | Refresh Token 并发刷新机制 | 高：旋转链竞态会把用户自己踢下线 | 新增 TK-01~TK-04：并发 401 **单飞**刷新；SEC-15 用例 | SYNC_PROTOCOL §12.2；SECURITY §2.2；TEST_PLAN §8 | TEST_PLAN 含 SEC-15 |
| C-04 | `users.time_zone` 作为服务端统一时区真值源 | 高：统计口径分裂 | 明确 `users.time_zone` 为真值源，`PATCH /users/me` 修改，历史 `occurred_local_date` 不变 | DATABASE §3.1；ACCOUNTING_RULES §9.1；API_SPEC §2.6 | 字段/文档检查 |
| C-05 | 设备撤销后的本地数据处理 | 高：可能丢待同步数据 | 新增 SYNC §11.5 七步规则（保留 Outbox、可导出、重新登录改写 `device_id`） | SYNC_PROTOCOL §11.5；PRD FR-10-10；SECURITY §2.3 | 检查 §11.5 存在 |
| C-06 | 组件页面清单统一（15 页 vs 8 页 vs 21 页） | 中高：阶段间交付不一致 | 统一为 **21 页（P01–P21）/ 9 个核心页**，四处一致 | UI_UX_SPEC §4；UI_COMPONENTS §3；PROJECT_PLAN §14；prompts/05、07 | `check_consistency` 页面行数 = 21 |
| C-07 | UI 验收路径与文档规范一致 | 中高：PHASE-05/07 验收口径不一 | 页面编号 P01–P21 贯穿 UI_UX_SPEC、UI_COMPONENTS、prompts/07 验收项 | 同上 | 同上 |
| C-08 | 手续费数据一致性约束（`transfers.fee_minor` vs 手续费交易） | 高：重复扣款或漏扣 | 新增 **INV-10** + `FEE_INCONSISTENCY` 错误码 + 应用层校验 + 测试断言；DB 触发器列为 Q-16 | ACCOUNTING_RULES INV-10 / D-AC-02/03；DATABASE §3.7；API_SPEC §1.3 | 检查 INV-10 存在 |
| C-09 | 所有新增依赖必须审批 | 高：技术栈失控 | 新增**依赖审批登记表**（PROJECT_PLAN §9.1），逐项列状态；AGENTS §2.2 引用 | PROJECT_PLAN §9.1；AGENTS §2.2；prompts/06 T-06-13 | 检查 §9.1 存在 |
| C-10 | 同步增量游标唯一化（`server_seq` 混称） | 高：客户端可能用错游标 | 统一为 `change_log.seq`；`server_seq` 仅作响应字段名；v1.0 遗留的批次序号字段已移除 | SYNC §2/§14；DATABASE §3.9 | 检查无活跃遗留字段 |
| C-11 | 本地版本与服务端版本混淆 | 高：误判冲突/误判已同步 | 引入 `local_revision` / `sync_base_version` / `version` 三列语义（V-01~V-05） | DATABASE §1/§4.0；SYNC §2.1；AGENTS A-11 | 检查三列字段 |
| C-12 | Outbox 折叠会吞掉"删除→恢复" | 高：静默丢数据 | 折叠矩阵 + `restore_epoch` + 继承最早基线与新 `client_op_id`（O-10/O-11） | SYNC §3.4 | 检查 `restore_epoch` / `base_payload` |

## 3. B 级：必须在指定阶段前解决（17 项）

| ID | 建议内容 | 风险 | 目标阶段（门禁） | 负责人 | 已登记的落点 |
| --- | --- | --- | --- | --- | --- |
| C-13 | 冲突记录保留期与清理任务（`expired` 状态） | 中 | **PHASE-15** | SYNC | SYNC §6.5 `expired`；DATABASE §6 保留策略 |
| C-14 | `idempotency_keys` 的 payload 哈希校验 | 中 | **PHASE-14** | BE | DATABASE §3.11 `payload_hash`；SYNC O-11 |
| C-15 | 服务端 `server_updated_at` 的生成方式（触发器 vs ORM） | 中 | **PHASE-14** | BE | prompts/14 T-14-14 |
| C-16 | 各资源"恢复"接口的版本保护 | 中 | **PHASE-14 / 15** | BE/SYNC | API_SPEC §3 恢复行；SYNC D-05 |
| C-17 | 弱网下 push 批次的顺序依赖（转账+手续费两条 op） | 中高 | **PHASE-15** | SYNC | SYNC §4.3 单事务；R-TR-08 |
| C-18 | 排序值 `sort_order` 并发修改的稳定性 | 中 | **PHASE-14** | BE | API_SPEC §1.3（`sort` 白名单）；DATABASE `idx_accounts_sort` |
| C-19 | 备注搜索的中文分词（MVP 用 LIKE） | 低中 | **PHASE-12** | FE | PRD FR-06-3 明确 LIKE；TEST_PLAN §3.2 |
| C-20 | 图表在数据量极小时的显示退化 | 低 | **PHASE-12** | FE | UI_UX_SPEC P15 空态；prompts/12 验收 3 |
| C-21 | Windows 高 DPI 下金额对齐与等宽数字 | 中 | **PHASE-07** | FE | UI_UX_SPEC §5 字体；TEST_PLAN §9.2 缩放矩阵 |
| C-22 | golden 测试的字体环境固定 | 中 | **PHASE-07** | FE | prompts/07 §12 失败处理 |
| C-23 | Android 系统备份导致的明文库泄露 | 高 | **PHASE-09** | FE | DATABASE §7.2（`allowBackup=false`） |
| C-24 | WAL 模式下的备份安全 | 高 | **PHASE-16** | FE | DATABASE §4.10；SECURITY §8.4；SEC-16 |
| C-25 | Windows ZIP ↔ MSIX 数据目录迁移 | 中 | **PHASE-18** | PM/FE | DATABASE §7.3；prompts/18 T-18-12 |
| C-26 | 迁移脚本在"老库"上的可重入性 | 中 | **PHASE-13** | BE | AGENTS §6.9；prompts/13 验收 10 |
| C-27 | 三方（Android/Windows/服务端）时区库版本一致性 | 中 | **PHASE-08 / 14** | ARCH | ACCOUNTING_RULES §9.2 时区库版本条 |
| C-28 | `change_log` 的物理清理与分区 | 中 | **PHASE-18** | BE | DATABASE §6；prompts/18 T-18-7 |
| C-29 | 数据导出 `schema_version` 的兼容矩阵 | 中 | **PHASE-16** | FE | PRD FR-11-3；API_SPEC §3.7 |

> **计数说明**：B 级 17 项 = 上表 17 行。其中 C-27 与 C-15 分别落在两个阶段，取最早者为门禁。

## 4. C 级：纳入 P1/P2 产品待办（4 项）

| ID | 建议内容 | 风险 | 去向 | 负责人 | 登记位置 |
| --- | --- | --- | --- | --- | --- |
| C-30 | 冲突中心"批量按服务端保留" | 低（MVP 冲突量预期极低） | **P1**（Q-17） | SYNC | OPEN_QUESTIONS Q-17；PRD §6.1 |
| C-31 | 统计报表自定义与导出 | 低 | **P1**（已列 P1） | FE | PRD §6 P1；PROJECT_PLAN §8 |
| C-32 | Windows 紧凑表格模式 | 低 | **P1** | FE | UI_COMPONENTS §4 |
| C-33 | 单设备多账号 profile | 低中 | **P1**（MVP 用导出→清空→登录） | FE | OPEN_QUESTIONS Q-11；SYNC A-03 |

---

## 5. F 类：后续阶段工作登记（不得丢失）

> 来源：审查报告中标注"F 类/后续阶段"的条目。这些**不是缺陷**，是已在路线图中但本轮不应实施的工作。登记在此以防遗漏。

| ID | 工作项 | 目标阶段 | 负责人 | 说明 |
| --- | --- | --- | --- | --- |
| F-01 | OpenAPI 骨架草案与 Apifox 导入约定 | PHASE-04 | ARCH | `docs/openapi-draft.yaml`（可选产物） |
| F-02 | 共享夹具库扩充到 ≥ 20 组并纳入 CI 双向执行 | PHASE-08 / 14 | ARCH/BE | `tests/fixtures/accounting/*.json` |
| F-03 | `dependency_guard` 脚本（Dart + Python 双向） | PHASE-06 | ARCH | `scripts/check_deps.py` + CI job |
| F-04 | SQLCipher 可行性 PoC（Android + Windows） | PHASE-09 | FE | D-06 强制项；结论写 `writeups/phase-09/encryption_feasibility.md` |
| F-05 | PostgreSQL 16 部署前验证（支持周期/兼容性/运维成本） | PHASE-18 | PM/BE | D-01 强制项 |
| F-06 | 跨端派生值一致性测试套件 | PHASE-17 | QA | `tests/integration/cross_platform_derived_test.py` |
| **F-07** | **原始条目内容未知（原件未归档）** | **待定** | **PM** | **保留位**：不得猜测、不得用现有条目顶替；原件到位后补登目标阶段与负责人 |
| **F-08** | **原始条目内容未知（原件未归档）** | **待定** | **PM** | **保留位**：同上 |

> **F 类数量口径（验收后修订）**：用户 2026-12-08 确认原始 F 类为 **8 项**。R1 只登记了 F-01～F-06，差集 2 项（F-07/F-08）因《PHASE-00 验收前审查报告》正文未归档而无法核实内容。按"不得伪造原件"原则，此处只保留编号位并标记 `UNMAPPED_PENDING_ORIGINAL`，不填写推测内容。逐条映射与关闭条件见 `management/reviews/phase-00/F_CLASS_MAPPING.md`。

---

## 6. 反向核对（避免"简单删除或忽略"）

| 检查 | 结果 |
| --- | --- |
| C-01 ~ C-33 是否全部有归属 | 是（A:12 + B:17 + C:4 = 33） |
| 每项是否写了目标阶段与负责人 | 是 |
| 是否有条目被删除或写成"不需要" | 否 |
| F 类是否登记 | 是（F-01 ~ F-08；其中 F-07/F-08 为保留位，内容待原件） |
| 是否有 C 类被强行塞进 MVP | 否（C 级 4 项全部标 P1/P2） |

**机械核对**：`scripts/check_c_coverage.ps1`（或 DSH 侧同义脚本）核对本表行数：33 条 C + 8 条 F。
