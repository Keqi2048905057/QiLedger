# 人工决策记录（DECISION_LOG）

> 只记录**人工确认**的决策。Agent 的提案不算决策，必须在此登记"决策人 + 日期 + 结论"后才生效。
> 决策一旦登记，对应 `docs/OPEN_QUESTIONS.md` 条目必须同步更新状态（DECIDED），**不得继续留在未解决列表**。

| ID | 日期 | 决策人 | 主题 | 结论（可执行） | 影响的文档/阶段 | 备注 |
| --- | --- | --- | --- | --- | --- | --- |
| DL-00 | 2026-12-08 | 发起人 | 项目定位 | Android + Windows 跨平台个人记账，Flutter + FastAPI | 全部 | 初始指令 |
| DL-01 | 2026-12-08 | 发起人 | 技术栈锁定 | Flutter/Dart/Riverpod/GoRouter/SQLite+Drift/Dio/fl_chart；Python/FastAPI/SQLAlchemy/Alembic；Docker/Nginx | AGENTS.md §2 | 初始指令 |
| DL-02 | 2026-12-08 | 发起人 | 数据隔离 | 客户端本地库独立，云端只经 API；禁止 P2P 共享数据库文件 | ARCHITECTURE P-04 | 初始指令 |
| DL-03 | 2026-12-08 | 发起人 | 金额与标识 | 金额整数最小单位；UUID 跨设备标识 | DATABASE、ACCOUNTING_RULES | 初始指令 |
| DL-04 | 2026-12-08 | 发起人 | 同步要求 | 必须设计 Outbox、增量同步、幂等、版本检测、冲突处理 | SYNC_PROTOCOL | 初始指令 |
| DL-05 | 2026-12-08 | 发起人 | 本轮范围 | 仅文档与规划，禁止业务代码 | 全项目 | 初始指令 |

## 一、PHASE-01 阻塞解除决策（E 类）

| ID | 日期 | 决策人 | 主题 | 结论（可执行） | 影响的文档/阶段 | 备注 |
| --- | --- | --- | --- | --- | --- | --- |
| DL-06 | 2026-12-08 | 发起人 | 信用卡还款需求（E-01） | 新增 PRD **FR-13 信用卡还款**：部分还款、账户变动、应还金额（`owed_minor = max(0,-balance)`）、可用额度（`credit_limit_minor + balance`）；还款以"资产账户 → 信用卡"转账实现；允许超额还款；MVP 不做最低还款/分期/利息 | PRD v1.1 FR-13、ACCOUNTING_RULES §2、API_SPEC §3.1/§3.4、PHASE-11 | 解除 E-01 |
| DL-07 | 2026-12-08 | 发起人 | 设置项阶段归属（E-02） | 货币符号与小数位 → **PHASE-07**；周起始日 → **PHASE-12**；同步开关 → **PHASE-15**；清除本地数据 → **PHASE-16**；主题 → PHASE-07 | PRD FR-12、PROJECT_PLAN §14、prompts/07,12,15,16 | 解除 E-02 |
| DL-08 | 2026-12-08 | 发起人 | 设备管理归属（E-03） | 设备列表 UI 并入 **PHASE-07**（外壳+占位）；设备数据接入（`GET /devices`）与远程移除（`DELETE /devices/{id}`）并入 **PHASE-13**；会话撤销策略与设备管理 E2E 并入 **PHASE-15**；不新增独立阶段 | PRD FR-10-8~10、API_SPEC §2.7/§2.8、PHASE_DEPENDENCIES §6 | 解除 E-03 / D-11 |
| DL-09 | 2026-12-08 | 发起人 | MVP/P1 边界统一（E-04） | PRD §6 为**唯一权威**边界表，逐项标注去向（P1/P2/P3）；PROJECT_PLAN §7/§8 必须与之逐条一致；"MVP 不做"不得与"P1 计划"并存歧义 | PRD §6、PROJECT_PLAN §7/§8 | 解除 E-04 |
| DL-10 | 2026-12-08 | 发起人 | 服务器地址配置（E-05） | **MVP 不提供自托管服务器地址设置**；客户端只使用编译期内置的单一 HTTPS API 基址；用户可配置地址推迟至 **P1**，且 P1 实现必须强制 HTTPS + 证书校验 | PRD FR-12-4b/FR-12-5、API_SPEC §Base URL、PHASE-13/18 | 解除 E-05 |
| DL-11 | 2026-12-08 | 发起人 | 注册邮箱验证（E-06） | **MVP 注册不验证邮箱，仅做格式校验**；如后续引入验证机制（P1），单独设计并与找回密码一并评估 | PRD FR-10-1、API_SPEC §2.1、PHASE-13 | 解除 E-06 |
| DL-12 | 2026-12-08 | 发起人 | 文档数量与状态纠正（E-07） | 以实际文件为准：`docs/*.md` **14 份**（含 GLOSSARY、OPEN_QUESTIONS），外加 `docs/decisions/ADR-001` **1 份**，合计 **15 份 markdown**；阶段 **19 个**（00~18）；提示词 **19 份**；台账 **6 份 + 整改 3 份**；全部统计口径在本轮统一并在检查脚本中自动核对 | README、PROJECT_PLAN §19、PHASE_STATUS、INITIALIZATION_CHECK | 解除 E-07 |

## 二、用户推荐决策 D-01 ~ D-11（本轮正式登记）

> **2026-12-08 最终验收复核**：发起人已对 D-01～D-11 逐项复核。**D-03 暂缓**（保留为 PHASE-06 硬门禁），其余 10 项确认。逐项状态见 §四.1。

| ID | 日期 | 决策人 | 主题 | 结论（可执行） | 影响的文档/阶段 | 备注 |
| --- | --- | --- | --- | --- | --- | --- |
| D-01 | 2026-12-08 | 发起人 | 主数据库 | 选择 **PostgreSQL** 作为主数据库；初期以 **PostgreSQL 16** 为设计基线；部署前仍须验证支持周期、兼容性与运维成本 | ADR-001（→ Accepted）、DATABASE、PHASE-03/18 | 原 OPEN_QUESTIONS Q-01 |
| D-02 | 2026-12-08 | 发起人 | 冲突策略 | 金额、账户、币种、交易类型及账务明细等**关键财务字段不允许自动 LWW**；涉及财务数据的冲突必须进入**人工确认流程**；非财务字段仅允许在互不冲突且满足明确规则时自动合并 | SYNC_PROTOCOL §6.2（F/S/W/M 四级）、PHASE-15 | 原 Q-07；F 级禁止合并 |
| D-03 | 2026-12-08 | 发起人 | 包名与发布者 | Android `applicationId` 与 Windows Publisher Identity **暂时保留待用户确认**；**不得虚构**域名或发布者标识；**必须在 PHASE-06 正式创建工程前解决** | PHASE-06（硬门禁）、OPEN_QUESTIONS Q-08 | 仍为 OPEN，已挂门禁 |
| D-04 | 2026-12-08 | 发起人 | 账务双端实现 | 采用**统一账务规则文档 + Dart 与 Python 两套实现 + 共享 JSON 测试夹具**；两个平台必须运行**相同**账务测试样例；增加**跨端派生值一致性检查** | ACCOUNTING_RULES §12、TEST_PLAN、PHASE-08/14/17 | 原 Q-10 |
| D-05 | 2026-12-08 | 发起人 | 时间口径 | 采用**本地日期锚点**：账单至少保存 `occurred_at`、`occurred_local_date`、`occurred_tz`、`occurred_offset_minutes`；**历史记账日期不因用户修改当前时区而自动改变** | DATABASE §3.6/§3.7、ACCOUNTING_RULES §9、PRD FR-03-6、API_SPEC §1.5 | — |
| D-06 | 2026-12-08 | 发起人 | 本地数据库加密 | 列为 **P1**；**PHASE-09 必须进行 Android 与 Windows 加密实现可行性验证**；**不得在未验证 Windows 原生依赖的情况下声称跨平台数据库加密已完成**；MVP 必须明确记录未加密的残余风险 | SECURITY §5、DATABASE §7.4、PHASE-09/16 | 原 Q-04 |
| D-07 | 2026-12-08 | 发起人 | 备份加密 | 列为 **P1**；MVP 必须明确提示导出文件的隐私风险；正式加密备份必须使用**经验证的加密格式**并提供**恢复测试** | SECURITY §8、PRD FR-11-6/7、PHASE-16 | — |
| D-08 | 2026-12-08 | 发起人 | Windows 分发 | **ZIP 首发**；MSIX 作为后续扩展；必须记录不同分发方式的**数据目录迁移要求** | DATABASE §7.3、PHASE-18 | 原 Q-05 |
| D-09 | 2026-12-08 | 发起人 | 时区库 | 采用**成熟 IANA 时区库**；评估并登记 `timezone` 与 `flutter_timezone` 两项依赖；**禁止**自写简单 UTC 偏移算法代替完整时区数据库 | ARCHITECTURE §3（依赖清单）、PHASE-06 依赖审批、ACCOUNTING_RULES §9 | 两项依赖需 PHASE-06 审批 |
| D-10 | 2026-12-08 | 发起人 | 最低系统版本 | 暂定 **Android 10+**（API 29）、**Windows 10 22H2 / Windows 11**；**PHASE-06 必须验证** Flutter、插件与目标系统兼容性，并记录最低版本策略 | PROJECT_PLAN §5.1、TEST_PLAN §9.2、PHASE-06 | — |
| D-11 | 2026-12-08 | 发起人 | 设备管理归属 | **不新增独立阶段**：设备管理 UI 并入 **PHASE-07**；设备 API、会话撤销、远程退出并入 **PHASE-13 ~ PHASE-15**，职责必须写清 | PHASE_DEPENDENCIES §6、PRD FR-10-8~10、prompts/07,13,15 | 与 DL-08 一致 |

## 三、PHASE-00-R1 整改技术决策（Agent 提出，用户任务书已授权范围）

| ID | 日期 | 决策人 | 主题 | 结论 | 影响的文档 | 备注 |
| --- | --- | --- | --- | --- | --- | --- |
| DL-13 | 2026-12-08 | 发起人（R1 任务书授权） | 版本计数器拆分 | 客户端 `local_revision`（本地）+ `sync_base_version`（同步基线）+ `version`（服务端只读镜像）三列分离；本地编辑**只**增 `local_revision` | DATABASE §1、SYNC §2.1 | 修 B-03/B-04 |
| DL-14 | 2026-12-08 | 同上 | 增量游标 | 唯一游标为服务端 `change_log.seq`；`server_seq` 只作为响应字段名 | SYNC §2、DATABASE §3.9 | 修 B-01 |
| DL-15 | 2026-12-08 | 同上 | 冲突记录同步模型 | `sync_conflicts` 为服务端权威（`sync_model='server_authoritative'`），客户端 `conflicts` 为只读镜像，通过 `change_log`（`entity='conflict'`）下发 | SYNC §6.7、DATABASE §3.10 | 修 B-11 |
| DL-16 | 2026-12-08 | 同上 | 迁移目录 | 服务端迁移目录唯一为 `backend/alembic/`；删除 v1.0 误建的 `backend/migrations/` | DATABASE §1.3、PHASE-03/13/14 | 修 B-23 |
| DL-17 | 2026-12-08 | 同上 | Windows 数据路径 | `%LOCALAPPDATA%\Ledger\data\ledger.db`（不用 `%APPDATA%`）；WAL 备份必须用 `VACUUM INTO` | DATABASE §4.10/§7.3 | 修 B-Windows |

## 四、PHASE-00 最终验收决策（发起人书面决定，2026-12-08）

> 依据：用户《PHASE-00-R1 最终验收确认与阶段放行》。本节是 PHASE-00 进入 `COMPLETED` 的唯一授权来源。

| ID | 日期 | 决策人 | 主题 | 结论（可执行） | 影响的文档/阶段 | 备注 |
| --- | --- | --- | --- | --- | --- | --- |
| **DL-18** | 2026-12-08 | 发起人 | PHASE-00 最终验收与阶段放行 | **通过**。PHASE-00 → `COMPLETED`；PHASE-01 保持 `NOT_STARTED`，由发起人另行启动；本轮**不执行** PHASE-01，不编写产品需求、不修改业务代码 | `management/PHASE_STATUS.md`、`management/PHASE00_FINAL_ACCEPTANCE.md` | 用户明确授权写入 COMPLETED |
| **DL-19** | 2026-12-08 | 发起人 | 账务口径最终确认 | ① INV-08 采用 `NetWorth = SUM(balance_minor) WHERE include_in_net_worth = true`；② 资产正、负债负的统一余额语义；③ MVP 仅 CNY，未授权多币种账户不得进入资产求和；④ 退款计入退款**实际发生月份**；⑤ 退款是原消费分类的**负向支出调整**，不计入普通收入；⑥ 退款必须关联原交易，保留原交易日期，不得自动修改历史月份 | `docs/ACCOUNTING_RULES.md` §0/§1.3/§4/§7.3（新增 R-RF-11/12、INV-08 币种守卫）、PHASE-08/14/17 | 无公式变更；仅将⑤⑥显式成条，并补 `counted` 的 CNY/2 条件 |
| **DL-20** | 2026-12-08 | 发起人 | F 类追溯与原始报告归档 | 原始 F 类为 **8 项**，R1 登记 6 项。F-01～F-06 按编号直通；F-07/F-08 因原件未归档，保留编号并标记 `UNMAPPED_PENDING_ORIGINAL`，**不得推断、不得伪造、不得用现有条目顶替**。建立 `management/reviews/phase-00/` 归档目录与映射文档；Q-21/Q-22 跟踪，**PHASE-04 启动前**关闭 | `management/reviews/phase-00/`、`management/remediation/C_AND_F_CLASS_TRIAGE.md`、`docs/OPEN_QUESTIONS.md` | 不阻塞 PHASE-01 |
| **DL-21** | 2026-12-08 | 发起人 | D-03 硬门禁维持 | D-03（Android `applicationId` 与 Windows Publisher Identity）**暂缓**，状态保持 OPEN；**PHASE-06 正式创建工程前必须由发起人给出**，不得虚构域名或发布者标识 | `management/PHASE_STATUS.md`、`docs/OPEN_QUESTIONS.md` Q-08、`prompts/06_PROJECT_SCAFFOLD.md` | 硬门禁不变 |

### 4.1 D-01 ~ D-11 最终验收状态

| 决策 | 最终状态 | 说明 |
| --- | --- | --- |
| D-01 PostgreSQL 16 设计基线 | **已确认** | 部署前验证仍由 F-05 / PHASE-18 执行 |
| D-02 财务关键字段禁止自动 LWW | **已确认** | F 级字段清单见 `docs/SYNC_PROTOCOL.md` §6.2 |
| D-03 包名与发布者 | **暂缓（OPEN）** | PHASE-06 硬门禁，见 DL-21 |
| D-04 规则文档单一 + 双端实现 + 共享夹具 | **已确认** | PHASE-08/14/17 |
| D-05 本地日期锚点 | **已确认** | 历史账单不因时区变化重排 |
| D-06 数据库加密 P1 + PHASE-09 可行性验证 | **已确认** | F-04 |
| D-07 加密备份 P1 + MVP 风险提示 | **已确认** | PHASE-16 |
| D-08 Windows ZIP 首发 / MSIX 后续 | **已确认** | PHASE-18 |
| D-09 成熟 IANA 时区库 | **已确认** | 依赖审批在 PHASE-06 |
| D-10 Android 10+ / Win10 22H2+ | **已确认（暂定基线）** | PHASE-06 验证兼容性 |
| D-11 设备管理不新增阶段 | **已确认** | 07 / 13～15 三层职责 |

> **编号消歧**：`docs/SYNC_PROTOCOL.md` §9「删除传播」使用局部编号 `D-01`～`D-07`（如 D-05 = 恢复规则），与本节全局决策编号**不是同一套**。引用全局决策时必须写「D-03 / Q-08」或「DL-21」，不得只写 `D-03` 以免与同步规则混淆。

> **格式修复（PHASE-01，内容零变更）**：上述消歧说明原被插入在表格中间，导致 D-04～D-11 行脱离表格渲染；现已移至表后（登记 Q-26）。

## 登记格式

```text
| D-XX / DL-XX | YYYY-MM-DD | 姓名 | 主题 | 结论（一句话，可执行） | 影响范围 | 关联 OPEN_QUESTIONS 编号 |
```
