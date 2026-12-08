# 阶段状态台账（PHASE_STATUS）

| 项目 | 内容 |
| --- | --- |
| 台账版本 | **v2.0（PHASE-00-R1 整改后）** |
| 最后更新 | 2026-12-08 |
| 阶段总数 | **19 个**（PHASE-00 ~ PHASE-18） |
| 状态取值 | NOT_STARTED / IN_PROGRESS / BLOCKED / REVIEW_REQUIRED / COMPLETED / REJECTED |

> **规则**
> 1. 只有"证据齐全"（交付文件存在 + 测试命令已运行 + 输出已记录 + 人工审核通过）才允许 `COMPLETED`。
> 2. Agent 只能把状态改为 `IN_PROGRESS`、`BLOCKED`、`REVIEW_REQUIRED`；`COMPLETED` 与 `REJECTED` 只能由人工审核后写入。
> 3. 每次状态变化必须在 §5"历史"追加一行（日期 + 变更 + 证据链接）。
> 4. 本表阶段名称与前置依赖必须与 `docs/PROJECT_PLAN.md` §17/§18、`management/PHASE_DEPENDENCIES.md` 完全一致（由 `scripts/check_consistency.ps1` 自动核对）。

---

## 0. 状态总览

| 阶段 | 名称 | 类型 | 状态 | 前置条件 | 交付文件 | 测试 | 未解决问题 | 审核 |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| PHASE-00 | 项目管理初始化 | 管理 | **REVIEW_REQUIRED** | — | 见 §1.1 | 机械检查 **97/97** + C/F 覆盖 **39/39**（见 §1.2） | 无 B/E 类未修复项；Q-08/Q-11/Q-12 待人工 | 待人工 |
| PHASE-01 | 产品需求确认 | 文档 | NOT_STARTED | 00 COMPLETED | — | — | — | — |
| PHASE-02 | 系统架构设计 | 文档 | NOT_STARTED | 01 COMPLETED | — | — | — | — |
| PHASE-03 | 数据库设计 | 文档 | NOT_STARTED | 02 COMPLETED；ADR-001 Accepted | — | — | — | — |
| PHASE-04 | API 与同步协议设计 | 文档 | NOT_STARTED | 02、03 COMPLETED | — | — | — | — |
| PHASE-05 | UI/UX 设计 | 文档 | NOT_STARTED | 01、02 COMPLETED | — | — | — | — |
| PHASE-06 | 工程脚手架 | 代码 | NOT_STARTED | 02、04 COMPLETED；**D-03 包名已确认**；依赖审批完成 | — | — | — | — |
| PHASE-07 | Flutter 应用外壳 | 代码 | NOT_STARTED | 05、06 COMPLETED | — | — | — | — |
| PHASE-08 | 账务引擎 | 代码 | NOT_STARTED | 01、03、05 COMPLETED | — | — | — | — |
| PHASE-09 | 本地数据库 | 代码 | NOT_STARTED | 03、06、07、08 COMPLETED | — | — | — | — |
| PHASE-10 | 账户与分类 | 代码 | NOT_STARTED | 07、08、09 COMPLETED | — | — | — | — |
| PHASE-11 | 交易管理 | 代码 | NOT_STARTED | 08、09、10 COMPLETED | — | — | — | — |
| PHASE-12 | 首页/预算/统计 | 代码 | NOT_STARTED | 11 COMPLETED | — | — | — | — |
| PHASE-13 | 后端基座与认证 | 代码 | NOT_STARTED | 02、04、06 COMPLETED | — | — | — | — |
| PHASE-14 | 后端业务 API | 代码 | NOT_STARTED | 13 COMPLETED | — | — | — | — |
| PHASE-15 | 跨设备同步 | 代码 | NOT_STARTED | 09、11、12、14 COMPLETED | — | — | — | — |
| PHASE-16 | 安全/备份/导入导出 | 代码 | NOT_STARTED | 11、13 COMPLETED | — | — | — | — |
| PHASE-17 | 集成测试 | 测试 | NOT_STARTED | 12、15、16 COMPLETED | — | — | — | — |
| PHASE-18 | 发布部署 | 运维 | NOT_STARTED | 14、17 COMPLETED | — | — | — | — |

---

## 1. PHASE-00 详情（含 PHASE-00-R1 整改轮）

### 1.1 交付文件

| 类别 | 文件 | 数量 | 存在 |
| --- | --- | --- | --- |
| 根 | `AGENTS.md`、`README.md`、`.gitignore` | 3 | 是 |
| docs | `docs/*.md`（14 份，含 GLOSSARY、OPEN_QUESTIONS） | 14 | 是 |
| docs/decisions | `ADR-001-TECH-STACK.md` | 1 | 是 |
| prompts | `00` ~ `18` | 19 | 是 |
| management | PHASE_STATUS / PHASE_DEPENDENCIES / CHANGELOG / HANDOFF_TEMPLATE / DECISION_LOG / INITIALIZATION_CHECK / PHASE00_REMEDIATION / INITIALIZATION_REPORT_R1 | 8 | 是 |
| management/remediation | C_AND_F_CLASS_TRIAGE.md / check_output_r1.md | 2 | 是 |
| scripts | check_consistency.ps1 / check_c_coverage.ps1 | 2 | 是 |
| 目录 | client/ backend/ deploy/ tests/ writeups/ | 5 | 是（空占位 + .gitkeep） |

> **设计文档 markdown 合计 = 14 + 1 = 15 份**（E-07 口径修正）。

### 1.2 测试情况（真实运行）

| 检查项 | 命令 | 结果 | 证据 |
| --- | --- | --- | --- |
| 机械一致性（82 项） | `powershell -NoProfile -ExecutionPolicy Bypass -File scripts/check_consistency.ps1 -OutputPath management/remediation/check_output_r1.md` | **82 / 82 通过** | `management/remediation/check_output_r1.md` |
| C/F 覆盖（39 项） | `powershell -NoProfile -ExecutionPolicy Bypass -File scripts/check_c_coverage.ps1` | **33 + 6 全覆盖** | 命令输出 |
| 乱码扫描 | 脚本 `2.integrity` 组 | 0 处 U+FFFD，代码块全闭合 | 同上 |
| 交叉引用 | 脚本 `5.refs` 组 | 无悬空引用 | 同上 |
| Git 卫生 | `git remote -v` / `git ls-files` | 无远程、无敏感文件 | 脚本 `11.git` 组 |

### 1.3 未解决问题

**B / E 类：全部修复**（`management/PHASE00_REMEDIATION.md` §4）。无 BLOCKED 项。

**仍开放的人工决策（不阻塞 PHASE-00 复验，阻塞后续阶段）**：

| ID | 事项 | 阻塞阶段 |
| --- | --- | --- |
| Q-08 / D-03 | Android `applicationId` 与 Windows Publisher Identity | **PHASE-06（硬门禁）** |
| Q-11 | 单设备多账号切换策略 | PHASE-09 |
| Q-12 | 官方 API 域名与证书 | PHASE-18 |
| Q-15 | 同步字段分级是否用共享 JSON 配置 | PHASE-15 |
| Q-16 | 手续费一致性是否加触发器 | PHASE-14 |
| Q-17 | 冲突"批量按服务端保留"是否进 MVP | PHASE-15 |
| Q-18 | Windows 证书固定是否 MVP 启用 | PHASE-13 |
| Q-19 / Q-20 | Android 10+ / Win10 22H2+ 兼容性验证 | PHASE-06 |

### 1.4 审核结论

**待人工审核。** 本轮（R1）已完成 B-01~B-31、E-01~E-07 的实际修改并通过机械复验，状态保持 `REVIEW_REQUIRED`。人工审核通过后由**人**把本行改为 `COMPLETED`，并解锁 PHASE-01。

### 1.5 历史

| 日期 | 变更 | 证据 |
| --- | --- | --- |
| 2026-12-08 | 建立台账，PHASE-00 → `REVIEW_REQUIRED`（v1.0 初始化） | 初始 `INITIALIZATION_CHECK.md` |
| 2026-12-08 | 独立审查判定不具备通过条件（B-01~B-31 / C-01~C-33 / D-01~D-11 / E-01~E-07） | 审查报告（正文未入仓） |
| 2026-12-08 | 建立本地 Git 仓库与 `.gitignore`，基线提交 `3e472bb`（61 文件，无远程） | `git log --oneline` |
| 2026-12-08 | **PHASE-00-R1 整改**：同步协议 v2.0、账务规则 v2.0、数据库 v2.0、PRD v1.1、19 份提示词重写、台账重写 | `management/PHASE00_REMEDIATION.md` |
| 2026-12-08 | 机械复验 82/82 通过；C/F 覆盖 39/39；状态保持 `REVIEW_REQUIRED` | `management/remediation/check_output_r1.md`、`management/INITIALIZATION_REPORT_R1.md` |

---

## 2. 阶段记录模板（后续阶段复制使用）

```
### PHASE-XX 详情

#### 2.1 交付文件
| 文件 | 说明 |

#### 2.2 测试情况
| 命令 | 运行位置 | 结果 | 输出摘要 | 覆盖率 |

#### 2.3 未解决问题
-

#### 2.4 人工确认事项
-

#### 2.5 审核结论

#### 2.6 历史
| 日期 | 变更 | 证据 |
```

---

## 3. 全局未解决问题（跨阶段）

| ID | 问题 | 阻塞阶段 | 状态 |
| --- | --- | --- | --- |
| Q-08 | `applicationId` / Publisher Identity | **06（硬门禁）** | OPEN |
| Q-11 | 单设备多账号切换策略 | 09 | OPEN |
| Q-12 | 官方 API 域名与证书 | 18 | OPEN |
| Q-15 | 字段分级是否共享 JSON | 15 | OPEN |
| Q-16 | 手续费触发器兜底 | 14 | OPEN |
| Q-17 | 冲突批量按服务端保留 | 15 | OPEN |
| Q-18 | 证书固定是否 MVP | 13 | OPEN |
| Q-19 | Android 10+ 兼容性验证 | 06 | OPEN |
| Q-20 | Windows 10 22H2+ 是否足够 | 06 | OPEN |
| T-01 | 本机未安装 Flutter SDK（`Get-Command flutter` 验证不存在） | 06 | OPEN |
| T-02 | 本机未安装 Docker（`Get-Command docker` 验证不存在） | 13 | OPEN |
| T-03 | 本机 Python 3.11.9 可用（PHASE-13 建议 3.12） | 13 | OPEN |
| T-04 | 本机无 `pwsh`（仅 Windows PowerShell 5.1），脚本需 BOM 编码 | 06 | OPEN |

## 4. 环境事实（本轮实测）

| 项 | 结果 |
| --- | --- |
| 工作目录 | `E:\Desktop\Ledger` |
| Git | `git version 2.53.0.windows.2`，仓库已初始化，**无远程** |
| Python | 3.11.9（`E:\Programmingtools\python\python.exe`） |
| Node | 已安装（`E:\Programmingtools\nodejs\node.exe`） |
| Flutter / Dart | **未安装** |
| Docker | **未安装** |
| PowerShell | 5.1（无 `pwsh`） |
