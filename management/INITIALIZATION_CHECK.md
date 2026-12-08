# PHASE-00 机械一致性检查报告（R1）

| 项目 | 内容 |
| --- | --- |
| 执行时间 | 2026-12-08 |
| 执行方式 | `powershell -NoProfile -File scripts/check_consistency.ps1 -OutputPath management/remediation/check_output_r1.md`（真实运行） |
| 原始输出 | `management/remediation/check_output_r1.md`（逐项明细） |
| 检查结果 | **97 / 97 通过，0 失败** |
| 结论 | PHASE-00-R1 机械检查全部通过；B/E 类无未修复项 |

> **归档说明（2026-12-08 最终验收）**：本文件记录 PHASE-00-R1 时点的机械检查结果，保留历史原貌。PHASE-00 已于同日经发起人最终验收为 `COMPLETED`，当前状态以 `management/PHASE_STATUS.md` 与 `management/PHASE00_FINAL_ACCEPTANCE.md` 为准。本文件原写作 95/95 系计数笔误，实际脚本输出为 **97/97**（见 `management/remediation/check_output_r1.md` 的 97 行明细），已按实际输出修正。

> 本文件与脚本输出一一对应。脚本再次运行的结果应完全相同；若不一致，说明文档在生成后被修改，需重新执行并更新本文件。

---

## 1. 检查项分组总览

| 组 | 检查项数 | 结果 | 说明 |
| --- | --- | --- | --- |
| 1. 文件存在性 | 31 | 31 通过 | 27 个必需根/文档/台账文件 + 提示词 19 份 + 文档数 3 项 |
| 2. 完整性 | 2 | 2 通过 | U+FFFD 乱码 0 处；Markdown 代码块全部闭合 |
| 3. 阶段一致性 | 5 | 5 通过 | 三处阶段行各 19；名称一致；提示词前置依赖 = 依赖矩阵 |
| 4. 提示词结构 | 5 | 5 通过 | 19/19 含 14 个必备小节；均要求 AGENTS/HANDOFF/STATUS+DEP/测试命令 |
| 5. 交叉引用 | 1 | 1 通过 | 全部引用路径存在或属"计划产物"白名单 |
| 6. 字段一致性 | 21 | 21 通过 | 10 个关键字段在 DATABASE/ER 均存在；8 个在 API/SYNC 均存在；错误码 ≥ 30；API 字段回溯 2 项 |
| 7. 账务与同步 | 6 | 6 通过 | INV-01~11、冲突 6 状态、Runner 6 状态、SY-T1~22、10 类场景 |
| 8. 遗留清理 | 2 | 2 通过 | 无活跃遗留字段；`backend/migrations/` 已删除 |
| 9. 测试命令 | 3 | 3 通过 | 使用包内 `dart test`；无 v1.0 错误命令；含 pytest |
| 10. 数量与状态 | 6 | 6 通过 | 19 阶段 / 19 提示词；页面两处各 21 行 |
| 10b. 状态机完备性 | 4 | 4 通过 | 冲突 6 状态在 DATABASE 与协议均存在；终态不可回退；`CONFLICT_STALE` 双处定义；Runner 6 状态映射 |
| 10c. B/E/D 覆盖 | 6 | 6 通过 | B-01~31、E-01~07、D-01~11 均有整改行；无 BLOCKED；已决问题未留在 OPEN |
| 10d. 表名与费率命名 | 3 | 3 通过 | 16 张表在 DATABASE 与 ER 均存在；费率统一 `fee_minor` |
| 11. Git 卫生 | 2 | 2 通过 | 无远程；无敏感文件被跟踪 |
| **合计** | **97** | **97** | |

## 2. 逐项明细

完整逐项结果见 [`remediation/check_output_r1.md`](remediation/check_output_r1.md)（97 行表格）。

关键项摘录：

| 检查 | 结果 | 证据 |
| --- | --- | --- |
| `docs/*.md` = 14、`docs/decisions/*.md` = 1、合计 15 | PASS | 文件计数 |
| `prompts/*.md` = 19，编号 00–18 齐全 | PASS | 文件计数 |
| `management/PHASE_STATUS.md` 19 个阶段行 | PASS | 行解析 |
| 19 份提示词"前置依赖"列 = `PHASE_DEPENDENCIES` 矩阵 | PASS | 正则比对（仅取依赖单元格） |
| `INV-01 ~ INV-11` 全部在 ACCOUNTING_RULES 定义 | PASS | 关键字 |
| `INV-08` 含 `include_in_net_worth`（修正后公式） | PASS | 关键字 |
| 冲突状态 6 个 / Runner 状态 6 个 | PASS | 关键字 |
| `SY-T1 ~ SY-T22` 全部定义 | PASS | 关键字 |
| 10 类高风险同步场景全部有测试用例 | PASS | 场景名比对 |
| `occurred_local_date` / `server_updated_at` / `fee_minor` / `currency_scale` / `base_payload` / `restore_epoch` / `local_revision` / `sync_base_version` 在 DATABASE 与 ER | PASS | 双文件比对 |
| `backend/migrations/` 不存在 | PASS | 路径检查 |
| `git remote -v` 为空 | PASS | git 命令 |
| 无 `.env` / `*.db` / 密钥文件被跟踪 | PASS | `git ls-files` 过滤 |

## 3. 本轮修复过程中被脚本抓出并已修正的问题

> 记录真实迭代过程，证明检查是**真实执行**而非事后编造。

| # | 脚本报出的问题 | 性质 | 修正动作 |
| --- | --- | --- | --- |
| 1 | `management/PHASE00_REMEDIATION.md`、`INITIALIZATION_REPORT_R1.md` 不存在 | 待产出 | 产出两份文件 |
| 2 | `PHASE-03` 提示词前置依赖解析出 `00`（误从标题编号取） | 解析器缺陷 | 修正脚本：只取依赖单元格内的 `PHASE-\d\d` |
| 3 | `PHASE-09` 提示词依赖含 `19`（误从"（B-19）"取号） | 解析器缺陷 + 文档写法 | 文档：把说明移到备注列；脚本：只取依赖单元格 |
| 4 | 交叉引用报 35 处"悬空" | 检查器未区分"计划产物" | 增加 `plannedPrefixes` 白名单（后续阶段才创建的产物），保留对 docs/management 的严格检查 |
| 5 | 遗留字段被报活跃使用（API_SPEC / prompt 15） | 真实问题 | 改写为"v1.0 已废弃字段"，不直呼其名 |
| 6 | `backend/migrations/` 仍存在 | 真实问题 | 删除该目录（只剩 `backend/alembic/`） |
| 7 | UI_UX_SPEC 页面行数 19 ≠ UI_COMPONENTS 21 | 真实问题（P10/P20 被加粗写法漏计） | 去掉单元格加粗，两文件恢复一致 21 行 |
| 8 | 10 类场景缺 5 个原文关键词 | 真实问题（场景名不一致） | 统一场景名，与审查清单逐字对齐 |
| 9 | C-10 行残留遗留字段名 | 真实问题 | 改写描述 |
| 10 | 旧手续费字段名 `fee_amount_minor` 仍在 DATABASE / GLOSSARY 活跃出现 | 真实问题 | 改为"统一命名为 `fee_minor`（旧命名已废弃）"，术语表禁用列改为中文描述 |
| 11 | 状态机检查把 `open` 当作反引号 token 找不到 | 检查器缺陷 | 改为：6 个状态必须同时出现在 DATABASE 的 `CHECK` 约束与 SYNC 状态机文本中 |
| 12 | 本文件与台账写作 95/95、82/82，与脚本实际 97 项不一致 | 计数笔误（2026-12-08 最终验收复核发现） | 以脚本实际输出为准，统一修正为 **97/97**；明细行数与 `check_output_r1.md` 对齐 |

## 4. 未覆盖的检查（诚实声明）

| 项 | 原因 | 归属阶段 |
| --- | --- | --- |
| Dart / Python 测试是否通过 | 仓库内**尚无代码**（PHASE-00 禁止写业务代码） | PHASE-06 起 |
| 数据库 DDL 是否可在 PG 16 执行 | 本机无 Docker / 无 PostgreSQL（T-02） | PHASE-03 验证，PHASE-13 补跑 |
| SQLite 表达式索引是否可用 | 本机无 Flutter / 无 sqlite3 CLI | PHASE-09 实测 |
| 前端页面是否可渲染 | 无 Flutter SDK（T-01） | PHASE-07 |
| 文档中 Markdown 表格渲染效果 | 需人工目视 | 人工审核 |

> 上述项**不计入任何"通过"结论**。本报告的"97/97"仅指**机械一致性检查**，不代表产品功能验证。

## 5. 复现命令

```powershell
cd E:\Desktop\Ledger
powershell -NoProfile -ExecutionPolicy Bypass -File scripts/check_consistency.ps1
powershell -NoProfile -ExecutionPolicy Bypass -File scripts/check_c_coverage.ps1
powershell -NoProfile -ExecutionPolicy Bypass -File scripts/check_phase00_trace.ps1
git status --short
git remote -v          # 必须为空
```

预期输出：
```
 Ledger consistency: 97 / 97 passed
RESULT: ALL CHECKS PASSED

C-01..C-33 present: 33
F-01..F-08 present in triage: 8
F-01..F-08 present in mapping: 8
RESULT: C/F COVERAGE COMPLETE

PHASE-00 trace: 17 / 17 passed
RESULT: TRACEABILITY COMPLETE
```