# PHASE-00-R1 整改总报告（INITIALIZATION_REPORT_R1）

| 项目 | 内容 |
| --- | --- |
| 报告编号 | PHASE-00-R1 |
| 执行日期 | 2026-12-08 |
| 阶段类型 | 管理（PHASE-00 的整改轮，**不是新功能开发阶段**） |
| 整改前基线 | Git commit `3e472bb`（61 个文件，无远程仓库） |
| 阶段状态 | **REVIEW_REQUIRED**（B/E 类全部修复并通过机械复验，等待人工最终审核） |
| 是否可以提交用户审核 | **可以**（B 类 31/31、E 类 7/7 全部实际修改；机械检查 97/97；无 BLOCKED 项） |
| 是否进入 PHASE-01 | **否**，必须由人工批准后另行发起 |

> **验收后记（2026-12-08）**：本报告记录 R1 提交时点的状态（`REVIEW_REQUIRED`）。发起人已于同日作出最终验收决定：PHASE-00 → `COMPLETED`，PHASE-01 保持 `NOT_STARTED`。当前状态以 `management/PHASE_STATUS.md` 与 `management/PHASE00_FINAL_ACCEPTANCE.md` 为准；本报告正文保留历史原貌，不追改。

---

## 1. 执行摘要

PHASE-00 经独立审查被判定为 REVIEW_REQUIRED，发现 31 项必须修改（B-01~B-31）、33 项建议优化（C-01~C-33）、11 项待决策（D-01~D-11）、6 项 PHASE-01 阻塞（E-01~E-06）与 1 项文档状态问题（E-07）。

本轮整改完成了以下工作：

1. **决策落地**：D-01 ~ D-11 全部登记进 `management/DECISION_LOG.md`，并同步改写 `docs/OPEN_QUESTIONS.md`（已决项移出待决列表，D-03 保留为 OPEN 并挂 PHASE-06 硬门禁）。
2. **解除 PHASE-01 阻塞**：E-01 ~ E-07 全部关闭（新增 FR-13 信用卡还款、FR-14 匿名合并；设置项与设备管理阶段归属；MVP/P1 边界统一；服务端地址固定；注册不验证邮箱；数量口径纠正）。
3. **账务与同步核心重写**：`SYNC_PROTOCOL.md` 升级到 v2.0（双版本计数器、`change_log.seq` 游标、完整五类报文、三向合并、F/S/W/M 字段分级、Outbox 折叠矩阵、统一冲突状态机、匿名合并、设备撤销保护）；`ACCOUNTING_RULES.md` 修正 INV-08 并新增 INV-09/INV-10、本地日期锚点、DST 规则、单币种强制校验。
4. **数据库与平台设计**：`DATABASE.md` v2.0 补齐客户端字段级 DDL（9 张表）、`server_updated_at`、时间锚点四字段、币种量纲、循环外键与手续费一致性；Windows 数据目录改 `%LOCALAPPDATA%`、WAL 安全备份、单实例写入、加密真实边界。
5. **工程与文档规范**：统一 `backend/alembic/`（删除 `backend/migrations/`）、Flutter pub workspace、逐包测试命令；19 份提示词全部按 17 段结构重写（含 §0 开卷确认、必读文档、测试要求、交接单要求）。
6. **机械复验**：新增 `scripts/check_consistency.ps1`（97 项）与 `scripts/check_c_coverage.ps1`（C/F 覆盖），真实运行并逐轮修复被发现的问题。

## 2. 整改前后对比

| 维度 | 整改前（v1.0） | 整改后（R1） |
| --- | --- | --- |
| 同步协议 | v1.0，摘要级；Outbox "删除优先"折叠会吞掉删除→恢复；本地 `version` 自增；`update_at` 做 LWW；`client_seq`/`next_push_hint` 无定义 | **v2.0**，报文完整；折叠矩阵 + `restore_epoch`；三列版本语义；`server_updated_at`；字段删除并列入"已移除项" |
| 净资产公式 | `Σ资产 − Σowed`（重复扣减、忽略 `include_in_net_worth`） | `Σ in-scope balance`（带符号），附 4 组反例与修正说明 |
| 时间口径 | 仅 `occurred_at`（UTC） | 四字段本地日期锚点 + 自洽校验 + DST gap/fold 规则 |
| 币种 | "MVP 单币种"仅口头 | 全表 `currency`+`currency_scale`，两端强制校验 + `CURRENCY_NOT_SUPPORTED` |
| 手续费 | `fee_minor` 与交易可能不一致 | INV-10 + `FEE_INCONSISTENCY` + 测试断言（触发器列 Q-16） |
| 客户端数据库 | 只有表格摘要 | 9 张表字段级 DDL，含索引/CHECK/生成列 |
| Windows 存储 | `%APPDATA%`，直接复制 `.db` 备份 | `%LOCALAPPDATA%`，`VACUUM INTO`，单实例锁，ZIP/MSIX 迁移规则 |
| 迁移目录 | `backend/migrations/` 与 `backend/alembic/` 并存 | 唯一 `backend/alembic/` |
| 测试命令 | `dart test packages/ledger_domain` 等必失败命令 | 逐包 `cd <pkg> && dart test`；禁交叉执行 |
| 页面口径 | 8 / 15 / 21 三种说法 | 统一 **21 页（P01–P21）/ 9 核心页**，四处一致并由脚本核对 |
| 信用卡还款 | 无需求 | FR-13（12 条）+ ACCOUNTING/API/UI/PHASE-11 全链路 |
| 匿名用户 | 未定义 | `local_user_uuid` + 七步合并 + 6 条规则 |
| 设备管理 | 一句话 | UI(07)/API(13)/E2E(15) 三层职责表 + P20 页面 + SEC-13 |
| 提示词结构 | 部分缺必读文档与测试要求 | 19/19 统一 17 段，含开卷确认与交接要求 |
| 数量口径 | README / PHASE_STATUS / PLAN 互相矛盾 | 19 阶段 / 19 提示词 / 15 份设计文档 / 台账 8 份 + 自动核对 |
| 版本控制 | 无 Git 仓库 | 本地仓库 + `.gitignore` + 基线提交，**无远程** |

## 3. 关键整改内容（按领域）

### 3.1 账务规则（ACCOUNTING_RULES v2.0）

- **INV-08 修正**：见 §2 与 `ACCOUNTING_RULES.md` §0「INV-08 为何要修正」，含四组反例（现金 5000 + 贷款正余额 2000 / 信用卡超额还款 / `include_in_net_worth=false`）。
- 新增 **INV-09**（`refunded_minor` 派生一致）、**INV-10**（手续费一致）、**INV-11**（转账两条流向同生同灭）。
- 退款计入**自身**日期所属月份（§7.3），不再回溯历史月。
- 本地日期锚点（§9.1）+ DST gap/fold 同结果要求（§9.2，Dart 与 Python 必须一致）。
- 单币种强制（§1.3）+ 聚合溢出校验（§1.2）。
- 双端实现与共享夹具规范（§12），含夹具 JSON 最小格式。

### 3.2 同步协议（SYNC_PROTOCOL v2.0）

- §2.1 三列版本语义（V-01~V-05）：本地编辑只增 `local_revision`。
- §3 Outbox：`base_payload`、`restore_epoch`、`state`；折叠条件 C1~C4 + 结果矩阵；O-10/O-11 堵住幂等键复用漏洞。
- §4 push：`batch_id` 替代 `client_seq`；判定表 8 条；单事务。
- §5 pull：`next_cursor`/`has_more`；PL-06 取消"跳过自身回放"；PL-07 本地有 pending 不得覆盖。
- §6 冲突：F/S/W/M 四级字段；决策表 T1~T9；三向合并 M-01~M-05；6 状态机；resolve 返回 `authoritative_payload` 并写 `change_log`。
- §7 bootstrap：`snapshot_cursor` 语义与"本地 pending 保护"。
- §8 匿名合并：`local_user_uuid`、七步流程、A-01~A-07。
- §11.5 设备撤销后七步处理。
- §12 状态机 + 并发刷新单飞（TK-01~TK-04）。
- §13 SY-T1~SY-T22（覆盖审查要求的 10 类场景）。
- §14 已移除项表（v1.0 遗留字段）。

### 3.3 数据库（DATABASE v2.0）

- 服务端 12 张表逐字段，含 `server_updated_at`、`occurred_local_date` 等。
- 客户端 9 张表字段级 DDL（含 `outbox`、`sync_state`、`conflicts`、`app_settings`）。
- 循环外键（`source_transfer_id` ↔ `fee_transaction_id`）建表顺序与 `ALTER` 说明。
- `uq_transfers_fee_tx`、`ck_transfers_fee_link` 保证手续费一致性。
- §7 平台约束：时区/DST、Android 备份配置、Windows 路径与迁移、加密真实边界。

### 3.4 PRD v1.1 与边界统一

- FR-13 信用卡还款（12 条，含"明确不做"清单）。
- FR-14 匿名离线身份与登录合并（6 条）。
- FR-10-8/9/10 设备管理（UI/API/本地行为）。
- FR-12 增加"实现阶段"列；FR-12-5 固定 API 基址。
- §6 MVP/P1 边界唯一权威 + §6.1 逐项去向表。

### 3.5 工程与提示词

- `AGENTS.md` 新增 §0 六步开场动作、A-10/A-11 原则、§8 同步规范、§13.2 状态机、§15 违反处理。
- 19 份提示词统一结构，每份含：开卷确认 / 阶段目标 / 前置依赖 / 必读文档表 / 执行任务 / 允许与禁止范围 / 技术约束 / 交付文件 / 验收标准 / 测试要求 / 人工确认 / 失败处理 / 完成条件 / 交接要求。
- 每份提示词显式要求：必读 `AGENTS.md`、必读本阶段设计文档、必读 `PHASE_STATUS`+`PHASE_DEPENDENCIES`、使用 `HANDOFF_TEMPLATE.md`、未运行测试不得标记完成。

## 4. 复验结果（真实运行）

### 4.1 机械一致性检查

```text
Ledger consistency: 97 / 97 passed
RESULT: ALL CHECKS PASSED
```

明细见 [`remediation/check_output_r1.md`](remediation/check_output_r1.md)。

### 4.2 C/F 覆盖检查

```text
C-01..C-33 present: 33
F-01..F-06 present: 6
C rows total in table: 33
RESULT: C/F COVERAGE COMPLETE
```

### 4.3 迭代修复记录

复验过程中脚本累计抓到 11 个问题（解析器/检查器缺陷 4 个、真实文档问题 7 个），全部修复后重跑至 97/97。详见 `INITIALIZATION_CHECK.md` §3。

## 5. 未验证事项（诚实声明）

| 项 | 原因 | 计划验证阶段 |
| --- | --- | --- |
| Dart / Python 代码测试 | PHASE-00 明令禁止写业务代码，仓库内无代码 | PHASE-06 起 |
| PostgreSQL DDL 可执行性 | 本机无 Docker / 无 PG（T-02） | PHASE-03 记录，PHASE-13 补跑 |
| SQLite 表达式/生成列索引 | 本机无 Flutter / sqlite3 CLI | PHASE-09 实测 |
| Flutter 页面渲染与 golden | 无 Flutter SDK（T-01） | PHASE-07 |
| Windows SQLCipher 可行性 | 需真实 Windows 构建环境 | PHASE-09（D-06 强制） |
| PostgreSQL 16 支持周期与运维成本 | 需部署环境 | PHASE-18（D-01 强制） |
| 审查报告原文归档 | 报告正文未随任务书进入工作区 | 建议人工补充（见 `PHASE00_REMEDIATION.md` §0） |

> 以上**均未被标记为通过**，也未计入"97/97"。

## 6. 遗留风险与建议

| 风险 | 影响 | 建议 |
| --- | --- | --- |
| 审查报告正文缺失 | 编号与原文措辞的对应需人工核对 | 人工提供原件后，逐条复核 `PHASE00_REMEDIATION.md` 的映射 |
| Q-08 包名未定 | PHASE-06 将阻塞 | 在启动 PHASE-06 前给出 `applicationId` 与 Publisher Identity |
| Windows 明文数据库 | 设备共享风险 | MVP 发布说明必须写明；P1 依 D-06 落地 |
| 共享夹具尚未存在实体 | D-04 无法验证一致性 | PHASE-08 必须产出 ≥ 20 组夹具，PHASE-14 复用 |
| 同步协议复杂度 | PHASE-15 工期风险 | 严格按 SY-T1~T22 逐条验收，不做范围扩张 |

## 7. 需要人工确认的事项

1. **是否批准 PHASE-00 进入 `COMPLETED` 并解锁 PHASE-01**（本报告中 Agent 只能写到 `REVIEW_REQUIRED`）。
2. **INV-08 新公式**是否符合业务预期（负债正余额计入净资产、`include_in_net_worth=false` 排除）。
3. **退款计入自身月份**（而非原交易月份）是否接受。
4. **F 级字段清单**（金额/账户/币种/交易类型/账务明细/删除状态）是否完整。
5. **D-03 包名与发布者标识**（PHASE-06 硬门禁）。
6. **Q-11 单设备多账号策略**（PHASE-09 前）。
7. **Q-12 官方 API 域名**（PHASE-18 前）。
8. 是否认可"按问题域整体重写 + 编号映射"的整改方式（因审查报告正文缺失）。

## 8. 本轮交付清单

### 8.1 新增文件

| 文件 | 说明 |
| --- | --- |
| `.gitignore` | 忽略密钥/构建产物/本地数据库/导出文件 |
| `scripts/check_consistency.ps1` | 97 项机械一致性检查 |
| `scripts/check_c_coverage.ps1` | C/F 类覆盖检查 |
| `management/PHASE00_REMEDIATION.md` | B/E 类逐条整改记录 |
| `management/INITIALIZATION_REPORT_R1.md` | 本报告 |
| `management/remediation/C_AND_F_CLASS_TRIAGE.md` | C-01~C-33 + F-01~F-06 分级与落点 |
| `management/remediation/check_output_r1.md` | 机械检查原始输出 |

### 8.2 重写/修订文件

| 文件 | 版本 | 主要变更 |
| --- | --- | --- |
| `AGENTS.md` | v2.0 | §0 开场动作、A-10/A-11、§8 同步规范、§13.2 状态机 |
| `README.md` | v1.1 | 数量口径、目录结构、阅读顺序 |
| `docs/PROJECT_PLAN.md` | v1.1 | §5.1 最低版本、§7/§8 边界、§9.1 依赖审批、§14 21 页、§17 依赖修正、§18 门禁、§20 风险 |
| `docs/PRD.md` | v1.1 | FR-13/FR-14、FR-10-8~10、FR-12 阶段列、§6 边界权威 |
| `docs/ACCOUNTING_RULES.md` | v2.0 | INV-08 修正、INV-09~11、时间锚点、DST、币种、共享夹具 |
| `docs/DATABASE.md` | v2.0 | 字段级 DDL、`server_updated_at`、锚点、量纲、平台约束 |
| `docs/ER_DIAGRAM.md` | v2.0 | 逐字段对齐 + 核对清单 |
| `docs/API_SPEC.md` | v1.1 | 时间锚点、错误码扩充、设备 API、同步报文摘要、resolve 完整 |
| `docs/SYNC_PROTOCOL.md` | v2.0 | 全量重写（见 §3.2） |
| `docs/ARCHITECTURE.md` | v1.1 | P-02 修正、workspace、测试目录、CI job |
| `docs/UI_UX_SPEC.md` | v1.1 | 21 页、还款页、设备管理页、隐私/时区/DST 文案 |
| `docs/UI_COMPONENTS.md` | v1.1 | 21 行导航映射、新组件 |
| `docs/SECURITY.md` | v1.1 | 并发刷新、WAL 备份、加密边界、SEC-15~19 |
| `docs/TEST_PLAN.md` | v1.1 | 目录与命令、跨端一致性、兼容性矩阵、发布清单 |
| `docs/OPEN_QUESTIONS.md` | v2.0 | 已决项移出、新增 Q-11~Q-20、冲突留痕 C-01~C-16 |
| `docs/GLOSSARY.md` | v1.1 | 新增 12 个术语 |
| `docs/decisions/ADR-001-TECH-STACK.md` | v1.1 | 状态 Accepted、部署前验证 |
| `prompts/00`~`prompts/18` | v2.0 | 19 份统一结构重写 |
| `management/PHASE_STATUS.md` | v2.0 | 19 阶段表 + PHASE-00 详情 + 未决项 |
| `management/PHASE_DEPENDENCIES.md` | v2.0 | 依赖修正 + §6 设备职责 |
| `management/DECISION_LOG.md` | v2.0 | DL-00~DL-17 + D-01~D-11 |
| `management/CHANGELOG.md` | v1.1 | 追加 R1 条目 |
| `management/HANDOFF_TEMPLATE.md` | v2.0 | 新增 §0 开卷确认 + 自查项 |
| `management/INITIALIZATION_CHECK.md` | v2.0 | R1 真实检查结果 |

### 8.3 删除文件

| 路径 | 原因 |
| --- | --- |
| `backend/migrations/.gitkeep`（及目录） | 与 `backend/alembic/` 重复，B-23 |

### 8.4 未改动文件（说明理由）

| 文件 | 理由 |
| --- | --- |
| `writeups/planning/INITIALIZATION_REPORT.md` | 属过程记录，非交付物；按 AGENTS §5.3 保留历史 |
| 各目录 `.gitkeep` | 占位有效，无需变更 |

## 9. 下一步

1. **停止。** 不得自动进入 PHASE-01。
2. 等待人工阅读本报告与 `PHASE00_REMEDIATION.md`，回复 §7 的 8 项确认。
3. 人工确认后，由人工把 `PHASE_STATUS.md` 中 PHASE-00 改为 `COMPLETED`，并另行发起 PHASE-01。

---

**报告结束。**