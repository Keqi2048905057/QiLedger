# Ledger 待确认事项登记表（OPEN_QUESTIONS）

| 项目 | 内容 |
| --- | --- |
| 版本 | **v2.2（PHASE-01 需求确认）** |
| 用途 | 集中登记"尚未确认的技术决策"与"发现的技术冲突" |
| 规则 | 不得在未确认前把条目当冻结决策；不得悄悄删除条目——只允许追加"处理结果" |
| 状态取值 | `OPEN` 未决 / `DECIDED` 已决（需填决策人+日期）/ `DEFERRED` 推迟到某阶段 / `VOID` 作废 / `FIXED-PENDING-CONFIRM` 已按文档优先修正，待人工确认 |

---

## 一、已决事项（DECIDED，本轮由用户明确决策）

> 来源：PHASE-00-R1 任务书"二、用户已给出的推荐决策" D-01 ~ D-11。全部已登记到 `management/DECISION_LOG.md` 并**从待决列表移出**。

| ID | 事项 | 决策结论 | 决策人/日期 | 原编号 |
| --- | --- | --- | --- | --- |
| Q-01 | 主数据库 PostgreSQL vs MySQL | **PostgreSQL**；初期以 PG 16 为设计基线，部署前仍需验证支持周期、兼容性与运维成本 | 发起人 / 2026-12-08 | D-01（原 Q-01） |
| Q-07 | 金额类财务字段冲突是否允许自动合并 | **不允许**。金额/账户/币种/交易类型/账务明细等关键财务字段禁止自动 LWW；财务冲突必须人工确认。非财务字段仅在不冲突且满足明确规则时才可自动合并 | 发起人 / 2026-12-08 | D-02（原 Q-07） |
| Q-08 | Android applicationId 与 Windows Publisher Identity | **最终验收确认：暂缓**；不得虚构域名或发布者标识；**必须在 PHASE-06 正式创建工程前由发起人给出** | 发起人 / 2026-12-08 | D-03 |
| Q-10 | 账务规则实现方式（单一实现 vs 双端实现） | 采用**统一账务规则文档 + Dart/Python 两套实现 + 共享 JSON 测试夹具**；两端必须运行相同账务测试样例；增加跨端派生值一致性检查 | 发起人 / 2026-12-08 | D-04 |
| NEW-01 | 记账时间口径 | **本地日期锚点**：账单至少保存 `occurred_at` / `occurred_local_date` / `occurred_tz` / `occurred_offset_minutes`；历史记账日期不因修改当前时区而改变 | 发起人 / 2026-12-08 | D-05 |
| Q-04 | 本地数据库加密时机 | **P1**。PHASE-09 必须做 Android 与 Windows 加密实现可行性验证；Windows 原生依赖未验证前不得声称跨平台加密完成；MVP 必须记录未加密残余风险 | 发起人 / 2026-12-08 | D-06 |
| NEW-02 | 备份加密 | **P1**。MVP 必须明确提示导出文件隐私风险；正式加密备份须使用经验证的加密格式并提供恢复测试 | 发起人 / 2026-12-08 | D-07 |
| Q-05 | Windows 分发形态 | **ZIP 首发**；MSIX 作为后续扩展；必须记录不同分发方式的数据目录迁移要求 | 发起人 / 2026-12-08 | D-08 |
| NEW-03 | 时区实现 | 采用**成熟 IANA 时区库**；评估并登记 `timezone` 与 `flutter_timezone` 两项依赖；**禁止**自写简单 UTC 偏移算法代替完整时区数据库 | 发起人 / 2026-12-08 | D-09 |
| NEW-04 | 最低系统版本 | 暂定 **Android 10+**、**Windows 10 22H2 / Windows 11**；PHASE-06 必须验证 Flutter/插件/目标系统兼容性并记录最低版本策略 | 发起人 / 2026-12-08 | D-10 |
| NEW-05 | 设备管理归属 | **不新增独立阶段**。设备管理 UI 并入 **PHASE-07**；设备 API、会话撤销、远程退出并入 **PHASE-13~15**，职责边界见 `PHASE_DEPENDENCIES.md` §6 | 发起人 / 2026-12-08 | D-11 |
| Q-02 | Drift 是否使用 codegen | 使用 `drift_dev` + `build_runner`，schema 版本显式管理（PHASE-00-R1 采纳建议，PHASE-06 落地） | 发起人 / 2026-12-08 | — |
| Q-03 | Riverpod codegen | 使用 `flutter_riverpod` + `riverpod_generator`（同上） | 发起人 / 2026-12-08 | — |
| Q-06 | Android 后台同步（WorkManager） | **MVP 不做**，P1 评估（与 D-11 的 PHASE-15 职责一致） | 发起人 / 2026-12-08 | — |
| Q-09 | 账户余额派生 vs 缓存列 | **保持派生**，不增加缓存列（PHASE-03 关闭） | 发起人 / 2026-12-08 | — |
| E-06/Q-13 | 注册是否验证邮箱 | **MVP 不验证邮箱，仅格式校验**；如后续增加验证机制，单独设计（P1） | 发起人 / 2026-12-08 | — |
| E-05/Q-14 | 自托管服务器地址配置 | **推迟至 P1**；MVP 只允许编译期内置的 HTTPS API 基址，不允许任意配置不可信地址 | 发起人 / 2026-12-08 | — |

## 二、仍未决（OPEN）

| ID | 事项 | 现状 | 建议方案 | 决策影响 | 必须关闭的阶段 | 状态 |
| --- | --- | --- | --- | --- | --- | --- |
| **Q-11** | 单设备多账号切换策略 | 当前默认"导出→清空→登录 B"（SYNC §8.3 A-03） | MVP 维持该默认；P1 提供"多本地 profile" | 影响 PHASE-09 schema（是否加 local_profile 表） | **PHASE-09 前** | OPEN |
| **Q-12** | 官方 API 域名与证书 | 文档占位 `https://ledger.example.com/api/v1` | 部署前由发起人提供真实域名 | 影响 PHASE-13 客户端基址、PHASE-18 证书 | **PHASE-18 前** | OPEN |
| **Q-15** | Dart 与 Python 是否共用一套"规则配置 JSON"（如字段分级表） | 当前字段分级写在文档 + 两端代码常量 | 建议两端从同一 `tests/fixtures/sync/field_tiers.json` 读取，避免漂移 | 影响 PHASE-15 实现方式 | PHASE-15 前 | OPEN |
| **Q-16** | 手续费一致性是否加数据库触发器兜底 | 当前为应用层校验 + 测试断言 | PHASE-14 评估性能与复杂度后再定 | 影响 PHASE-14 迁移 | PHASE-14 前 | OPEN |
| **Q-17** | 冲突中心的"批量按服务端保留"是否进 MVP | 当前 MVP 只提供逐条解决 | 建议 P1（MVP 冲突量预期很低） | 影响 PHASE-15 范围 | PHASE-15 前 | OPEN |
| **Q-18** | Windows 证书固定（certificate pinning）是否在 MVP 启用 | 未定 | 建议 MVP 至少做域名白名单校验；pinning 视运维能力决定 | 影响 PHASE-13 | PHASE-13 前 | OPEN |
| **Q-19** | Android 最低版本由 8.0 上调至 10 的兼容性影响 | D-10 暂定 Android 10+ | PHASE-06 验证 Flutter/插件矩阵后确认 | 影响 PHASE-06/07 | PHASE-06 前 | OPEN |
| **Q-20** | Windows 10 22H2 之后是否支持 Win10 更早版本 | D-10 暂定 22H2 起 | PHASE-06 验证 Flutter Windows 最低要求 | 影响 PHASE-06/18 | PHASE-06 前 | OPEN |
| **Q-21** | 《PHASE-00 验收前审查报告》原件归档 | 工作区与 Git 全历史均无原件；`management/reviews/phase-00/ARCHIVE_INDEX.md` 已登记 `MISSING` | 由发起人提供原件/扫描件，存入归档目录并记录 SHA-256 | 影响 F-07/F-08 追溯完整性；不阻塞 PHASE-01 | **PHASE-04 前** | OPEN |
| **Q-22** | 原始 F 类 F-07/F-08 的条目内容与落点 | R1 仅登记 F-01～F-06；F-07/F-08 内容未知，已保留编号位（`UNMAPPED_PENDING_ORIGINAL`） | 原件归档后逐条映射，补登目标阶段与负责人；不得猜测 | 影响后续阶段工作范围完整性 | **PHASE-04 前** | OPEN |
| **Q-23** | PRD v1.2 冻结签字 | PRD 已更新为 v1.2（96 条需求 / 96 条功能用例 / E-01~E-32 / 平台矩阵 / 追踪矩阵），状态 `Approved-Pending` | 发起人逐节复核后签字，状态转 `Approved` | **阻塞 PHASE-02 启动**（阶段门禁：PRD 人工批准） | **PHASE-02 前** | OPEN |
| **Q-24** | `FR-12` 子编号由 `4a/4b/4c` 重整为 `4/5/6/7` | 已按纯数字重整并保留完整映射（PRD 附录 B）；`prompts/07`、`prompts/12`、`prompts/16`、`docs/API_SPEC.md`、`DECISION_LOG` DL-07 仍写旧编号，已在附录 B.1 给出桥接表且**未修改原件**（提示词属他人阶段、契约属冻结文档） | 确认映射；并决定是否在对应阶段的提示词修订窗口更新引用；若回退，则改回字母编号并调整检查脚本 | 影响 PRD、追踪矩阵、后续阶段引用方式 | PHASE-02 前 | FIXED-PENDING-CONFIRM |
| **Q-25** | `UI_UX_SPEC` §4 页面计数笔误（19 → 21） | 表内实际为 P01–P21，同节后文亦写"合计 21 个页面"；已按表格行数改为 21 | 确认以 21 为唯一口径（与 UI_COMPONENTS §3、PROJECT_PLAN §14 一致） | 影响 PHASE-05/07 页面清单验收 | PHASE-05 前 | FIXED-PENDING-CONFIRM |
| **Q-26** | `DECISION_LOG` §4.1 表格被说明段切断 | D-04～D-11 行原被"编号消歧"段落隔断，渲染脱离表格；已把该段移至表后，**内容零变更** | 确认格式修复；决策内容未改动 | 影响决策台账可读性，不影响结论 | PHASE-02 前 | FIXED-PENDING-CONFIRM |

## 三、已发现的技术冲突 / 差异点（处理留痕）

| ID | 冲突描述 | 影响 | 处理结果 | 状态 |
| --- | --- | --- | --- | --- |
| C-01 | "双端共用核心业务逻辑"与 Flutter 桌面端是独立进程 | 不能共享内存状态 | SYNC_PROTOCOL §1：端间一致性只经 API | 已记录 |
| C-02 | 离线记账与云端一致并存 | 必须 Outbox + 幂等 | ARCHITECTURE §5 + SYNC v2.0 | 已记录 |
| C-03 | Drift ≥ 2.32 原生平台无需 `sqlite3_flutter_libs` | 版本冲突风险 | ADR-001 §4：用 `package:sqlite3` + `drift/native` | 已记录 |
| C-04 | 整数最小单位与多币种小数位（JPY 0 位、KWD 3 位） | 字段设计 | MVP 固定 CNY/2；全表预留 `currency` + `currency_scale`；两端强制校验（ACCOUNTING_RULES §1.3） | **已解决** |
| C-05 | 软删除 + 唯一约束 | 重建同名失败 | 部分唯一索引 `WHERE deleted_at IS NULL`；SQLite 表达式索引用 `parent_key` 生成列替代 | **已解决** |
| C-06 | 用 `updated_at` 做 LWW 依赖客户端时钟 | 时钟偏移导致错误覆盖 | 新增服务端生成 `server_updated_at`；LWW 唯一基准（SYNC M-01） | **已解决** |
| C-07 | `INV-08` 净资产公式会重复扣减负债 | 净资产少算 | 改为带符号余额直接求和 + `include_in_net_worth` 过滤（ACCOUNTING_RULES §0） | **已解决** |
| C-08 | 本地编辑自增 `version` 被当作 `base_version` 提交 | 误判冲突/误判已同步 | 引入 `local_revision` / `sync_base_version` 双列（SYNC V-01~V-05） | **已解决** |
| C-09 | Outbox "删除优先"折叠会把"删除→恢复"折成永久删除 | 静默丢数据 | 折叠矩阵 + `restore_epoch` + 继承最早 `base_version`（SYNC §3.4） | **已解决** |
| C-10 | `next_push_hint` / `client_seq` 无定义却出现在报文 | 实现歧义 | 删除，改为 `batch_id` / `next_cursor` / `has_more` | **已解决** |
| C-11 | `migrations/` 与 `alembic/` 双目录 | 实现分叉 | 统一为 `backend/alembic/`，删除 `backend/migrations/` | **已解决** |
| C-12 | 测试命令 `dart test packages/ledger_domain` 与 pub workspace 实际布局不符 | PHASE-06/08 命令必失败 | 统一为 `cd client/packages/ledger_domain && dart test` | **已解决** |
| C-13 | Windows 数据库路径用 `%APPDATA%`（漫游目录） | 企业策略会同步数据库文件 | 改为 `%LOCALAPPDATA%\Ledger\data\ledger.db` | **已解决** |
| C-14 | WAL 模式下直接复制 `.db` 备份 | 丢失最近事务 | 强制 `VACUUM INTO` / `sqlite3_backup` API | **已解决** |
| C-15 | `transfers.fee_minor` 与手续费交易金额可能不一致 | 余额重复扣或漏扣 | INV-10 + 应用层校验 `FEE_INCONSISTENCY` + 测试断言 | **已解决** |
| C-16 | 循环外键 `transactions.source_transfer_id` ↔ `transfers.fee_transaction_id` | 迁移顺序出错 | DATABASE §3.7：先建表后 `ALTER ADD CONSTRAINT` | **已解决** |

## 四、人工确认清单（当前需要发起人回复）

1. **Q-23** PRD v1.2 冻结签字（**PHASE-02 启动前**；不签字则 PHASE-01 只能停在 `REVIEW_REQUIRED`）。
2. **Q-24 / Q-25 / Q-26** 本轮三处文档修正的确认（FR-12 编号重整、页面计数 21、DECISION_LOG 表格格式）；均为"已按文档优先修正，待确认"。
3. **Q-08 / D-03** Android `applicationId` 与 Windows Publisher Identity（**PHASE-06 硬门前必须给出**）。
4. **Q-11** 单设备多账号切换策略（PHASE-09 前）。
5. **Q-12** 官方 API 域名（PHASE-18 前）。
6. **Q-21 / Q-22** 原始审查报告归档与 F-07/F-08 内容核对（PHASE-04 前；不阻塞 PHASE-01）。

> PHASE-00 已于 2026-12-08 完成最终验收（`COMPLETED`）。PHASE-01 已于 2026-12-08 20:10 启动，交付 PRD v1.2 后置为 `REVIEW_REQUIRED`；Q-23 关闭前不得进入 PHASE-02。

## 五、历史条目去向（v1.0 → v2.0 → v2.2）

| 条目 | 去向 |
| --- | --- |
| Q-01 | → 已决（DECIDED，PostgreSQL） |
| Q-02 | → 已决（codegen 启用） |
| Q-03 | → 已决（riverpod_generator） |
| Q-04 | → 已决（P1，PHASE-09 验证） |
| Q-05 | → 已决（ZIP 首发，MSIX 扩展） |
| Q-06 | → 已决（MVP 不做，P1 评估） |
| Q-07 | → 已决（财务字段禁止自动合并） |
| Q-08 | → 保留待用户确认（D-03，PHASE-06 前必须解决） |
| Q-09 | → 已决（保持派生） |
| Q-10 | → 已决（双端实现 + 共享夹具） |
| §2 的 C-01~C-06 | 全部保留并追加处理结果；新增 C-07~C-16 |
| Q-21 / Q-22 | 保留（PHASE-04 前关闭） |
| **Q-23** | **新增**：PRD v1.2 冻结签字（PHASE-02 前） |
| **Q-24** | **新增**：FR-12 子编号重整确认（FIXED-PENDING-CONFIRM） |
| **Q-25** | **新增**：UI_UX_SPEC 页面计数 21 确认（FIXED-PENDING-CONFIRM） |
| **Q-26** | **新增**：DECISION_LOG 表格格式修复确认（FIXED-PENDING-CONFIRM） |
| 审查报告 F 类（原始 8 项） | F-01～F-06 已登记并核验落点；F-07/F-08 无原件、无内容，保留编号位 → **Q-21 / Q-22**（PHASE-04 前关闭） |
