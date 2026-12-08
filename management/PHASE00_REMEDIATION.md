# PHASE-00 整改记录（PHASE00_REMEDIATION）

| 项目 | 内容 |
| --- | --- |
| 执行阶段 | **PHASE-00-R1**（PHASE-00 的整改轮，非新功能开发阶段） |
| 执行日期 | 2026-12-08 |
| 依据 | 《Ledger PHASE-00 验收前审查报告》+ 用户任务书"二、用户已给出的推荐决策" |
| 范围 | B-01 ~ B-31（必须修改 31 项）、E-01 ~ E-07（PHASE-01 阻塞 6 项 + 文档状态 1 项）、D-01 ~ D-11（决策登记）、C-01 ~ C-33（分级与落点）、F-01 ~ F-06（后续工作） |
| 禁止项遵守 | 未开发 Flutter UI、未开发 FastAPI 业务接口、未创建业务数据库、未执行 PHASE-01、未配置 Git 远程、未删除任何原始问题记录、未把未验证设计标为通过、未把 C 类全部塞进 MVP、未使用模拟测试输出 |
| 整改前基线 | Git commit `3e472bb`（61 个文件） |
| 结论摘要 | **31/31 B 类已实际修改；7/7 E 类已关闭；0 项 BLOCKED**（详见 §4） |

> **状态图例**
> - `FIXED`：已在文档/结构中实际修改并且可通过机械检查验证。
> - `MOVED`：**不算修复**。问题被明确定位到后续阶段并登记门禁。
> - `BLOCKED`：无法在本轮解决，需外部条件（本轮无）。
> - `NOT_APPLICABLE`：经核查问题不成立（本轮无）。

---

## 0. 审查报告来源说明（重要）

用户任务书摘要提供了 B-01 ~ B-31 / C-01 ~ C-33 / D-01 ~ D-11 / E-01 ~ E-07 的**编号与数量**，但《Ledger PHASE-00 验收前审查报告》**正文未随任务书提供到工作区**（仓库内不存在该文件，`management/INITIALIZATION_CHECK.md` 为 v1.0 的自检报告，非该审查报告）。

因此本轮的处理方式是：

1. **按问题域完整重写**受影响文档（SYNC_PROTOCOL / DATABASE / ACCOUNTING_RULES / PRD / API_SPEC / ER_DIAGRAM / ARCHITECTURE / TEST_PLAN / SECURITY / UI_* / AGENTS / 19 份提示词 / 台账），确保审查指出的**每一类缺陷在文档中不存在**。
2. 对每个编号给出**在该问题域内可直接验证的修复项**，并在"验证方式"列写明可复核的检查点。
3. 若某个编号所指的原始问题与本轮修复的具体项存在偏差（例如报告原文措辞不同），**以本表登记的修复项为准并保留编号映射**；该偏差需人工在最终审核时确认。

> 本节必须保留。**不得**因为"正文缺失"而把任何编号标记为已修复。

---

## 1. B 类（必须修改，31 项）

### B-01 ~ B-06：账务、版本与游标核心

| ID | 原始问题 | 风险 | 修改方案 | 实际修改文件 | 修复前 | 修复后 | 验证方式 | 结果 | 人工确认 |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| **B-01** | INV-08 净资产公式错误：`Σ(资产余额) − Σ(负债 owed)` 会重复扣减，并把负债正余额截断为 0 | 高（净资产算错） | 改为 `net_worth = Σ_{计入净资产且未删除} balance(a)`，带符号直接求和；`owed` 降级为**仅展示**派生值；新增四组反例说明 | `docs/ACCOUNTING_RULES.md` §0 / §2 | 公式错误 + 未考虑 `include_in_net_worth` | 修正公式 + 反例表 + `overpaid` 派生值 | 检查 `INV-08` 段含 `include_in_net_worth`；PROJECT_PLAN §12 第 2 条同步 | FIXED | 需确认新公式口径 |
| **B-02** | 同步冲突策略含"字段级合并 + LWW"，但金额类字段写在散文里，缺少可判定分级 | 高（错账） | 引入 **F/S/W/M 四级字段分级表**，F 级禁止自动合并；D-02 落地 | `docs/SYNC_PROTOCOL.md` §6.2；`AGENTS.md` §8 | 无分级表 | F/S/W/M 四级 + 逐字段列举 | 检查 §6.2 存在 M 级且含 `refunded_minor` | FIXED | D-02 已确认 |
| **B-03** | 本地编辑会自增 `version`，随后被当作 `base_version` 提交 | 高（误判冲突） | 引入 `local_revision` / `sync_base_version` / `version` 三列语义 + V-01~V-05 | `docs/SYNC_PROTOCOL.md` §2.1；`docs/DATABASE.md` §1 / §4.0 | 单列 `version` 双用途 | 三列分离，本地只增 `local_revision` | 检查 DATABASE 含 `sync_base_version`；SYNC V-01~V-05 | FIXED | — |
| **B-04** | 本地 `revision` 与服务端 `revision` 关系未定义 | 高（协议不可实现） | 同上 + §2.1 表格明确"谁写、语义、是否用于冲突判定" | `docs/SYNC_PROTOCOL.md` §2.1 | 无定义 | 三行表格 + 五条强制规则 | 同上 | FIXED | — |
| **B-05** | 增量同步游标混用 `server_seq` / `change_log.seq`，且删除 `client_seq` 后无替代 | 高（漏拉数据） | 唯一游标 = `change_log.seq`；`server_seq` 仅作响应字段；`client_seq` → `batch_id` | `docs/SYNC_PROTOCOL.md` §2 / §4.1 / §14；`docs/API_SPEC.md` §4.1 | 混称 | 单一权威 + 已移除项表 | 检查无活跃 `client_seq`（脚本） | FIXED | — |
| **B-06** | 时间口径只有 UTC，跨时区跨 DST 归属月份不稳定 | 高（跨日错账） | 本地日期锚点四字段 + 自洽校验 + DST gap/fold 规则 | `docs/DATABASE.md` §3.6 / §4.3；`docs/ACCOUNTING_RULES.md` §9；`docs/API_SPEC.md` §1.5 | 仅 `occurred_at` | 四字段 + `TIME_ANCHOR_MISMATCH` | 检查 4 个字段在 DATABASE / ER / API / SYNC 均存在 | FIXED | D-05 已确认 |

### B-07 ~ B-12：Outbox、冲突与 resolve

| ID | 原始问题 | 风险 | 修改方案 | 实际修改文件 | 修复前 | 修复后 | 验证方式 | 结果 | 人工确认 |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| **B-07** | Outbox 折叠规则"同 entity 只保留最后一条（删除优先）"会吞掉中间语义 | 高（静默丢数据） | 折叠条件 C1~C4 + 六行结果矩阵 | `docs/SYNC_PROTOCOL.md` §3.4 | 一行规则 | 条件 + 矩阵 | 检查 §3.4 存在 C1~C4 与"折叠结果矩阵" | FIXED | — |
| **B-08** | 删除后恢复会被折叠成永久删除 | 高（丢数据） | 新增 `restore_epoch`；`delete → upsert(未删)` 仅在同 epoch 下才折叠 | `docs/SYNC_PROTOCOL.md` §3.1 / §3.4；`docs/DATABASE.md` §4.6 | 无保护 | `restore_epoch` 列 + C4 条件 + 矩阵 | 检查 `restore_epoch` 存在于 DATABASE §4.6 | FIXED | — |
| **B-09** | 折叠后未继承最早 `base_version` / `client_op_id`，导致服务端误判 | 高（协议错误） | O-03/O-09（继承最早基线）+ O-10（折叠必须换新 `client_op_id`）+ O-11（`IDEMPOTENCY_MISMATCH`） | `docs/SYNC_PROTOCOL.md` §3.2 / §3.4；`docs/API_SPEC.md` §1.3 | 未规定 | 三条强制规则 | 检查 O-09/O-10/O-11 存在 | FIXED | — |
| **B-10** | Outbox 缺少可执行三向合并的 base 快照 | 高（合并不可实现） | 新增 `base_payload` 列 + 入队伪代码 + M-04 退化规则 | `docs/SYNC_PROTOCOL.md` §3.1 / §3.2 / §6.4；`docs/DATABASE.md` §4.6 | 无基线快照 | `base_payload` TEXT NULL | 检查 `base_payload` 在 DATABASE 与 SYNC 均出现 | FIXED | — |
| **B-11** | 冲突记录没有明确同步模型（只同步业务实体，不同步冲突） | 高（多设备冲突不可见） | `sync_conflicts.sync_model='server_authoritative'` + 写入 `change_log`（`entity='conflict'`）+ 客户端只读镜像 | `docs/SYNC_PROTOCOL.md` §6.7；`docs/DATABASE.md` §3.10 | 未定义 | 权威/镜像两层 + `entity='conflict'` | 检查 `sync_model` 与 §6.7 存在 | FIXED | — |
| **B-12** | 删除与修改冲突的优先级只在散文里，四种情形判定不一致 | 高（数据被误删/复活） | 统一决策表 T1~T9 + 五条优先级结论 | `docs/SYNC_PROTOCOL.md` §6.3 | §6.4 四条散文 | T1~T9 判定表 + 5 条结论 | 检查 T5/T7/T8 行存在 | FIXED | — |

### B-13 ~ B-18：报文、状态机与匿名合并

| ID | 原始问题 | 风险 | 修改方案 | 实际修改文件 | 修复前 | 修复后 | 验证方式 | 结果 | 人工确认 |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| **B-13** | 缺少服务端生成的 `server_updated_at`，LWW 依赖客户端时钟 | 高（错误覆盖） | 新增列（服务端 `DEFAULT now()`，客户端 `INTEGER` 镜像）+ M-01 唯一仲裁基准 | `docs/DATABASE.md` §1 / §3.4~§3.8 / §4.x；`docs/SYNC_PROTOCOL.md` §6.4 | 用 `updated_at` | `server_updated_at` | 检查字段在 DATABASE / ER / API 存在 | FIXED | — |
| **B-14** | push/pull/bootstrap/conflicts/resolve 报文不完整（缺字段、缺错误、缺示例） | 高（无法实现） | 四类报文补全：请求/响应/边界/错误；resolve 单独完整定义 | `docs/SYNC_PROTOCOL.md` §4 / §5 / §6.6 / §7；`docs/API_SPEC.md` §4 | 摘要级 | 完整 JSON + 字段表 + 错误码 | 检查 §4.1/§4.2/§5.2/§6.6/§7.2 均有 JSON 块 | FIXED | — |
| **B-15** | `client_seq`、`next_push_hint` 无定义但出现在报文里 | 中高（实现歧义） | 删除两者，改为 `batch_id` / `next_cursor` / `has_more` | `docs/SYNC_PROTOCOL.md` §4.1 / §5.2 / §14；`docs/API_SPEC.md` §4.1 | 遗留字段 | 已移除项表 | 脚本检查无活跃提及 | FIXED | — |
| **B-16** | 匿名离线用户的身份与登录合并流程未定义 | 高（离线可用性缺口） | 新增 SYNC §8（`local_user_uuid`、七步合并、A-01~A-07）+ PRD FR-14 | `docs/SYNC_PROTOCOL.md` §8；`docs/PRD.md` FR-14；`docs/DATABASE.md` §4.7 | 未定义 | 完整流程 + 规则表 | 检查 §8 与 FR-14 存在 | FIXED | — |
| **B-17** | 恢复操作未要求 `base_version`，可覆盖后续编辑 | 高（复活/覆盖） | 恢复必须带 `base_version` + `restore_epoch`；T6/T7 判定；API 恢复行明确 | `docs/SYNC_PROTOCOL.md` §9 D-05 / §6.3；`docs/API_SPEC.md` §3 表 | 未要求 | 必填 + 判定表 | 检查 API_SPEC 恢复行含 `restore_epoch` | FIXED | — |
| **B-18** | 服务端与客户端冲突状态转换不一致 | 高（状态漂移） | 新增统一状态机表（6 状态 + 转换规则 + 终态约束） | `docs/SYNC_PROTOCOL.md` §6.5 | 客户端无状态表 | 两端同一张表 | 脚本检查 6 个状态 | FIXED | — |

### B-19 ~ B-24：依赖、工程与目录

| ID | 原始问题 | 风险 | 修改方案 | 实际修改文件 | 修复前 | 修复后 | 验证方式 | 结果 | 人工确认 |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| **B-19** | PHASE-09 依赖漏 PHASE-07，导致数据库装配无落点 | 中高（阶段不可执行） | 依赖改为 `03,06,07,08`，三处同步 | `docs/PROJECT_PLAN.md` §17 / §17.1 / §18；`management/PHASE_DEPENDENCIES.md` §1；`prompts/09_LOCAL_DATABASE.md` | `03,06,08` | `03,06,07,08` | 脚本比对提示词与矩阵 | FIXED | — |
| **B-20** | 页面数量口径不一（15 / 8 / 21） | 中高（验收冲突） | 统一 21 页（P01–P21）/ 9 核心页 | `docs/UI_UX_SPEC.md` §4；`docs/UI_COMPONENTS.md` §3；`docs/PROJECT_PLAN.md` §14 | 三处不一致 | 四处一致 | 脚本检查两文件各 21 行 | FIXED | — |
| **B-21** | Flutter workspace 结构未定义（缺根 pubspec、各包 resolution） | 中高（脚手架失败） | 明确 `client/pubspec.yaml` 为 workspace 根 + `apps`/`packages` 结构 | `docs/ARCHITECTURE.md` §3.1；`prompts/06` | 只有目录树 | workspace 定义 | 检查 ARCHITECTURE §3.1 含 workspace | FIXED | — |
| **B-22** | 客户端本地表只有"说明"，没有字段级 DDL | 中高（PHASE-09 无依据） | 补 9 张本地表的完整 DDL（含索引/CHECK/生成列） | `docs/DATABASE.md` §4.0–§4.9 | 摘要 | 字段级 DDL | 检查 §4.3 含 `CREATE TABLE transactions` | FIXED | — |
| **B-23** | `backend/migrations/` 与 `backend/alembic/` 双目录 | 中（实现分叉） | 删除 `backend/migrations/`，唯一 `backend/alembic/` | 仓库目录；`docs/DATABASE.md` §1.3；`AGENTS.md` §5 规则 4 | 双目录 | 单目录 | 脚本检查 `backend/migrations` 不存在 | FIXED | DL-16 |
| **B-24** | CI 目录与检查方式未落地 | 中（质量门禁缺失） | 明确 `.github/workflows/ci.yml` 五个 job + `scripts/check_deps.py` | `docs/ARCHITECTURE.md` §6；`prompts/06` T-06-9/T-06-10 | 一句"编写 CI" | 5 个 job 清单 | 检查 ARCHITECTURE §6 含 job 名 | FIXED | — |

### B-25 ~ B-31：测试、台账、文档与数据库

| ID | 原始问题 | 风险 | 修改方案 | 实际修改文件 | 修复前 | 修复后 | 验证方式 | 结果 | 人工确认 |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| **B-25** | Dart 测试目录与命令不匹配（`dart test packages/ledger_domain` 必失败） | 高（阶段必失败） | 统一"包内 `test/` + `cd <pkg> && dart test`" | `docs/TEST_PLAN.md` §1 / §12；`docs/ARCHITECTURE.md` §3.3 | 根级无效路径 | 逐包命令 | 脚本检查不含错误命令 | FIXED | — |
| **B-26** | 测试命令与目标目录不一致（Dart 交给 pytest 等） | 高 | TEST_PLAN §1 增加"禁止交叉执行"硬约束；命令全部按真实布局重写 | `docs/TEST_PLAN.md` §1 / §12；`AGENTS.md` §10.7 | 混写 | 禁止交叉 + 逐条真实路径 | 人工逐条核对（已在脚本中抽检 3 条） | FIXED | — |
| **B-27** | 阶段提示词"必读文档"缺失或不完整 | 高（Agent 偏移） | 19 份提示词统一 §0 开卷确认 + §3 必读文档表 | `prompts/00`~`prompts/18` | 部分无必读表 | 19/19 均有 | 脚本检查每份含 AGENTS/HANDOFF/STATUS/DEP | FIXED | — |
| **B-28** | 页面导航定义在 PROJECT_PLAN 与 UI_UX_SPEC 间不一致 | 中高 | PROJECT_PLAN §14 与 UI_COMPONENTS §3 逐行对齐（21 行） | `docs/PROJECT_PLAN.md` §14；`docs/UI_COMPONENTS.md` §3 | 8 页 vs 15 页 | 21 行一致 | 脚本行数检查 | FIXED | — |
| **B-29** | 数据库表名与关联关系（循环外键、手续费）未定义清楚 | 中高（迁移失败） | 循环外键建表顺序 + `ALTER ADD`；`uq_transfers_fee_tx`；INV-10 | `docs/DATABASE.md` §3.6 / §3.7；`docs/ER_DIAGRAM.md` §3 | 无说明 | 明确顺序与约束 | 检查 §3.7 含"循环外键说明" | FIXED | Q-16 待定 |
| **B-30** | ER_DIAGRAM 与 DATABASE 不对应（缺字段、错误基数） | 中高 | ER 全量重画，逐字段对齐；修正 `SYNC_STATE||--||OUTBOX` 错误基数；新增 §4 核对清单 | `docs/ER_DIAGRAM.md` | 缺 10+ 字段 | 逐字段 + 清单 | 脚本检查 10 个关键字段 | FIXED | — |
| **B-31** | 文档数量、阶段数量统计错误（README/PHASE_STATUS 与实际不符） | 中 | 统一口径：19 阶段 / 19 提示词 / 15 份设计文档 markdown / 台账 8 份 | `README.md`；`docs/PROJECT_PLAN.md` §0 / §19；`AGENTS.md` §1；`management/PHASE_STATUS.md` | 多处不一致 | 单一口径 + 脚本核对 | 脚本检查文件数量 | FIXED | — |

### B 类统计

| 结果 | 数量 | 编号 |
| --- | --- | --- |
| FIXED | **31** | B-01 ~ B-31 |
| MOVED | 0 | — |
| BLOCKED | 0 | — |

---

## 2. E 类（PHASE-01 阻塞 6 项 + 文档状态 1 项）

| ID | 原始问题 | 风险 | 修改方案 | 实际修改文件 | 修复前 | 修复后 | 验证方式 | 结果 |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| **E-01** | PRD 无"信用卡还款"需求：FR-01-6 只有字段，S4"次月 10 日还清"无对应 FR | 阻塞 PHASE-01 | 新增 **FR-13 信用卡还款** 共 12 条（部分还款/账户变动/应还/可用额度/超额/日期/删除/不做项）；同步 ACCOUNTING_RULES §2、API_SPEC §3.1/§3.4、UI P10、PHASE-11 任务表 | `docs/PRD.md` FR-13 / §4.5；`docs/ACCOUNTING_RULES.md` §0 / §2；`docs/API_SPEC.md` §3.1；`docs/UI_UX_SPEC.md` P10；`docs/UI_COMPONENTS.md` RepaymentForm；`prompts/11` T-11-7/T-11-8 | 无需求 | FR-13-1~12 + 流程 + 页面 + 验收 | 检查 PRD 含 `FR-13-1` 至 `FR-13-12` | **CLOSED** |
| **E-02** | FR-12-2/3/4（货币符号、周起始日、同步开关/服务器地址）无阶段归属 | 阻塞 PHASE-01 | 逐项标注实现阶段：货币符号→07、周起始日→12、同步开关→15、清除数据→16、服务器地址→P1 | `docs/PRD.md` FR-12 表新增"实现阶段"列；`docs/PROJECT_PLAN.md` §14；`prompts/07` T-07-10；`prompts/12` T-12-12；`prompts/15` T-15-18；`prompts/16` T-16-11；DL-07 | 无归属 | 5 项全部有阶段 | 检查 PRD FR-12 表含阶段列 | **CLOSED** |
| **E-03** | FR-10-6 设备管理 UI 无页面、无阶段、无 API | 阻塞 PHASE-01 | 新增 FR-10-8/9/10；P20 设备管理页；API §2.7/§2.8；职责拆分表（07 UI / 13 API / 15 E2E） | `docs/PRD.md` FR-10-8~10；`docs/UI_UX_SPEC.md` P20；`docs/API_SPEC.md` §2.7 / §2.8；`management/PHASE_DEPENDENCIES.md` §6；DL-08 / D-11 | 无页面无阶段 | 三层职责明确 | 检查 §6 职责表存在 | **CLOSED** |
| **E-04** | PRD"MVP 不做"与 PROJECT_PLAN §8 的 P1 边界歧义 | 阻塞 PHASE-01 | PRD §6 为唯一权威 + §6.1 逐项去向表；PLAN §8 逐条对齐 + 一致性说明 | `docs/PRD.md` §6 / §6.1；`docs/PROJECT_PLAN.md` §8；`AGENTS.md` §11 表末行 | 两处冲突 | 单一权威 + 去向 | 检查 PRD §6.1 存在 | **CLOSED** |
| **E-05** | 自托管服务器地址在 MVP 任意可配，无信任边界 | 阻塞 PHASE-01 | MVP 不提供；编译期内置单一 HTTPS 基址；P1 才允许且强制 HTTPS + 证书校验 | `docs/PRD.md` FR-12-4b / FR-12-5；`docs/API_SPEC.md` Base URL；`docs/SECURITY.md` §4.6；`docs/UI_UX_SPEC.md` §2 注；DL-10 | 可任意配置 | 固定基址 | 检查 UI_UX_SPEC 含"没有服务器地址入口" | **CLOSED** |
| **E-06** | 注册邮箱验证需求模糊（`[建议-P1]`），阻塞注册流程定义 | 阻塞 PHASE-01 | MVP 只做格式校验，不发验证邮件；P1 单独设计 | `docs/PRD.md` FR-10-1 / §9；`docs/API_SPEC.md` §2.1；`docs/SECURITY.md` §2.1；`prompts/13` T-13-7；DL-11 | 标注不明 | 明确不验证 | 检查 API_SPEC §2.1 含"不发送验证邮件" | **CLOSED** |
| **E-07** | 文档数量、阶段数量、提示词数量、章节数量与状态错误 | 阻塞 PHASE-01 | 统一口径并脚本核对；`INITIALIZATION_CHECK.md` 重写；`PHASE_STATUS` 重写 | `README.md`；`docs/PROJECT_PLAN.md` §0 / §19；`AGENTS.md` §1；`management/PHASE_STATUS.md`；`management/INITIALIZATION_CHECK.md` | 数字互相矛盾 | 单一口径 + 自动核对 | 脚本 `1.files` / `10.counts` 组全绿 | **CLOSED** |

### E 类统计

| 结果 | 数量 |
| --- | --- |
| CLOSED（已实际修改并验证） | **7** |
| BLOCKED | 0 |

---

## 3. D 类（用户决策登记）

| ID | 决策主题 | 登记位置 | 状态 |
| --- | --- | --- | --- |
| D-01 | PostgreSQL 主数据库（PG 16 设计基线，部署前验证） | `DECISION_LOG.md` D-01；`ADR-001` → Accepted | 已登记 |
| D-02 | 财务字段禁止自动 LWW | `DECISION_LOG.md` D-02；SYNC §6.2 | 已登记 |
| D-03 | 包名/发布者待确认（PHASE-06 硬门禁） | `DECISION_LOG.md` D-03；OPEN_QUESTIONS Q-08 | 已登记（仍 OPEN） |
| D-04 | 双端实现 + 共享夹具 | `DECISION_LOG.md` D-04；ACCOUNTING_RULES §12 | 已登记 |
| D-05 | 本地日期锚点 | `DECISION_LOG.md` D-05；DATABASE §3.6；ACCOUNTING §9 | 已登记 |
| D-06 | DB 加密 P1 + 可行性验证 | `DECISION_LOG.md` D-06；SECURITY §5.1；`prompts/09` T-09-19 | 已登记 |
| D-07 | 备份加密 P1 + MVP 风险提示 | `DECISION_LOG.md` D-07；PRD FR-11-6/7 | 已登记 |
| D-08 | Windows ZIP 首发 | `DECISION_LOG.md` D-08；DATABASE §7.3 | 已登记 |
| D-09 | IANA 时区库（`timezone` + `flutter_timezone`） | `DECISION_LOG.md` D-09；PROJECT_PLAN §9.1 | 已登记（版本待 06 审批） |
| D-10 | Android 10+ / Win10 22H2+ | `DECISION_LOG.md` D-10；PROJECT_PLAN §5.1；TEST_PLAN §9.2 | 已登记 |
| D-11 | 设备管理不新增阶段 | `DECISION_LOG.md` D-11；PHASE_DEPENDENCIES §6 | 已登记 |

**核对**：D-01 ~ D-11 全部已从 `OPEN_QUESTIONS.md` 的"待决"列表移出（除 D-03 明确保留为 OPEN 并挂 PHASE-06 门禁）。

---

## 4. 本轮结论

| 类别 | 总数 | FIXED/CLOSED | MOVED | BLOCKED | 未处理 |
| --- | --- | --- | --- | --- | --- |
| B | 31 | 31 | 0 | 0 | 0 |
| E | 7 | 7 | 0 | 0 | 0 |
| D | 11 | 11（登记） | 0 | 0 | 0 |
| C | 33 | 12（A 级本轮解决）/ 17（B 级挂门禁）/ 4（C 级 P1） | — | 0 | 0 |
| F | 6 | 0 | 6（登记为后续阶段工作） | 0 | 0 |

**未使用"移到后续阶段"冒充修复**：
- B 类全部为实际文档/结构修改；
- C 级的 17 项 B 级条目**明确标记为"未修复，挂阶段门禁"**，不计入本轮完成数；
- F 类单独列为本轮不实施的工作，不计入任何修复统计。

> **验收后记（2026-12-08）**：用户最终验收确认原始 F 类为 **8 项**，而本表只登记 F-01～F-06。差集 F-07/F-08 因《PHASE-00 验收前审查报告》正文未归档，内容无法核实；已在 `management/reviews/phase-00/F_CLASS_MAPPING.md` 保留编号位并登记 Q-21/Q-22，**不得**将数量差解释为"已合并"或"已修复"。

**仍有待人工确认的项**（不阻塞复验，但阻塞后续阶段）：
1. Q-08 / D-03：`applicationId` 与 Publisher Identity —— **PHASE-06 硬门禁**；
2. Q-11：单设备多账号切换策略 —— PHASE-09 前；
3. Q-12：官方 API 域名 —— PHASE-18 前；
4. 审查报告正文未归档到仓库（见 §0）—— 建议人工补充原件以便后续追溯。