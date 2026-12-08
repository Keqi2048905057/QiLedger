# PHASE-00 项目管理初始化

| 字段 | 内容 |
| --- | --- |
| 阶段编号 | PHASE-00 |
| 阶段名称 | 项目管理初始化（工程管理体系建立） |
| 阶段类型 | 管理 |
| 前置依赖 | 无 |
| 本轮执行者 | 首席架构师 / 项目技术负责人 |
| 当前状态 | COMPLETED（2026-12-08 发起人最终验收通过，见 `management/PHASE00_FINAL_ACCEPTANCE.md`） |

---

## 0. 开卷确认（AGENTS.md §0 强制）

| # | 动作 | 完成 |
| --- | --- | --- |
| 1 | 完整阅读 `AGENTS.md` | [ ] |
| 2 | 阅读 `management/PHASE_STATUS.md` | [ ] |
| 3 | 阅读 `management/PHASE_DEPENDENCIES.md` | [ ] |
| 4 | 阅读本提示词 §3 全部"必读文档" | [ ] |
| 5 | 阅读 `docs/ARCHITECTURE.md` §6 依赖矩阵（涉及代码时） | [ ] |
| 6 | 填写 `management/HANDOFF_TEMPLATE.md` 第 0 节 | [ ] |

## 1. 阶段目标

1. 建立完整、可执行、可持续维护的工程管理体系，使后续 Agent **不依赖聊天记忆**即可按文档执行。
2. 产出产品规划、技术设计、阶段提示词、状态台账四类工件。
3. 明确所有"已确认决策"与"待确认建议"，禁止把未确认方案写成冻结结论。
4. 划定本轮禁止事项：不写业务代码、不建库、不起服务。

## 2. 前置依赖

无。本阶段是项目起点。

## 3. 必读文档

| 文档 | 关注章节 |
| --- | --- |
| `AGENTS.md` | 全文（尤其 §0 开场动作、§13 状态机、§14 禁止事项） |
| `README.md` | 全文 |
| `docs/PROJECT_PLAN.md` | 全文 |
| `docs/PRD.md` | 全文 |
| `docs/ARCHITECTURE.md` | 全文（§6 依赖矩阵） |
| `docs/DATABASE.md` | 全文 |
| `docs/ER_DIAGRAM.md` | 全文 |
| `docs/ACCOUNTING_RULES.md` | 全文 |
| `docs/API_SPEC.md` | 全文 |
| `docs/SYNC_PROTOCOL.md` | 全文 |
| `docs/UI_UX_SPEC.md` / `docs/UI_COMPONENTS.md` | 全文 |
| `docs/SECURITY.md` / `docs/TEST_PLAN.md` | 全文 |
| `docs/OPEN_QUESTIONS.md` / `docs/GLOSSARY.md` | 全文 |
| `docs/decisions/ADR-001-TECH-STACK.md` | 全文 |
| `management/*.md` | 全部 |
| 外部事实核对 | Drift 原生平台文档（https://drift.simonbinder.eu/platforms/vm/）：Drift ≥ 2.32 原生平台无需 `sqlite3_flutter_libs` |

## 4. 详细执行任务

| 序号 | 任务 | 产出 |
| --- | --- | --- |
| T-00-1 | 检查工作目录，确认是否已有文件、AGENTS、README、代码 | 目录状态报告 |
| T-00-2 | 复用整合已有内容，发现冲突登记 | `docs/OPEN_QUESTIONS.md` §3 |
| T-00-3 | 创建目录结构（docs/prompts/management/client/backend/deploy/tests/scripts/writeups） | 目录树 |
| T-00-4 | 编写 PROJECT_PLAN（20 个章节全覆盖） | `docs/PROJECT_PLAN.md` |
| T-00-5 | 编写 PRD（功能、流程、异常、验收、优先级边界） | `docs/PRD.md` |
| T-00-6 | 编写 ARCHITECTURE（客户端/后端/数据/同步/基础设施） | `docs/ARCHITECTURE.md` |
| T-00-7 | 编写 DATABASE + ER_DIAGRAM（含客户端字段级 DDL） | `docs/DATABASE.md`、`docs/ER_DIAGRAM.md` |
| T-00-8 | 编写 ACCOUNTING_RULES（INV-01~INV-11、共享夹具规范） | `docs/ACCOUNTING_RULES.md` |
| T-00-9 | 编写 API_SPEC（端点/错误码/分页/幂等/时间锚点） | `docs/API_SPEC.md` |
| T-00-10 | 编写 SYNC_PROTOCOL（Outbox/游标/幂等/三向合并/冲突/删除传播/bootstrap/断网恢复/状态机） | `docs/SYNC_PROTOCOL.md` |
| T-00-11 | 编写 UI_UX_SPEC + UI_COMPONENTS（令牌、四态、21 页清单、导航映射） | `docs/UI_UX_SPEC.md`、`docs/UI_COMPONENTS.md` |
| T-00-12 | 编写 SECURITY + TEST_PLAN | `docs/SECURITY.md`、`docs/TEST_PLAN.md` |
| T-00-13 | 编写 ADR-001（PostgreSQL vs MySQL 完整比较并给出结论） | `docs/decisions/ADR-001-TECH-STACK.md` |
| T-00-14 | 编写 OPEN_QUESTIONS + GLOSSARY | `docs/OPEN_QUESTIONS.md`、`docs/GLOSSARY.md` |
| T-00-15 | 编写 AGENTS.md（15 个章节，含 §0 开场动作与状态机） | `AGENTS.md` |
| T-00-16 | 编写 README.md | `README.md` |
| T-00-17 | 编写 19 份阶段提示词（00–18），统一 17 段结构 | `prompts/*.md` |
| T-00-18 | 编写台账（PHASE_STATUS、PHASE_DEPENDENCIES、CHANGELOG、HANDOFF_TEMPLATE、DECISION_LOG） | `management/*.md` |
| T-00-19 | 初始化本地 Git 仓库 + `.gitignore`，建立基线提交（**禁止配置远程、禁止 push**） | `.git/`、`.gitignore` |
| T-00-20 | 编写一致性检查脚本并执行 | `scripts/check_consistency.ps1` |
| T-00-21 | 输出机械检查报告与最终报告并停止 | `management/INITIALIZATION_CHECK.md`、`management/INITIALIZATION_REPORT_R1.md` |

## 5. 允许修改范围

- 仓库根：`AGENTS.md`、`README.md`、`.gitignore`、`docs/**`、`prompts/**`、`management/**`、`scripts/**`。
- 创建空目录与 `.gitkeep`：`client/**`、`backend/**`、`deploy/**`、`tests/**`、`writeups/**`。

## 6. 禁止修改范围

1. 不得创建任何 Flutter 业务页面、FastAPI 业务接口。
2. 不得创建数据库实例、迁移脚本、ORM 模型代码。
3. 不得启动任何后端服务。
4. 不得创建 `pubspec.yaml` / `pyproject.toml` 等工程依赖文件（属 PHASE-06）。
5. 不得配置 Git remote、不得 `push`（允许本地 `init` 与 `commit`）。
6. 不得提交任何密钥、令牌、`.env`、本地数据库文件。

## 7. 技术约束

- 金额整数最小单位；UUIDv7 标识；Offline-first；软删除；Outbox 同步；本地日期锚点。
- 文档中的一切"待确认"必须显式标注（`[建议-待确认]` / `[待定]`），不得伪装成结论。
- 文档之间必须交叉引用，形成可追溯链路。
- 数量口径：**19 个阶段**、**19 份提示词**、**15 份设计文档 markdown**（`docs/*.md` 14 + `docs/decisions/ADR-001` 1）。

## 8. 预期交付文件

| 类别 | 文件 | 数量 |
| --- | --- | --- |
| 根 | `AGENTS.md`、`README.md`、`.gitignore` | 3 |
| docs | 14 份 `docs/*.md` | 14 |
| docs/decisions | `ADR-001-TECH-STACK.md` | 1 |
| prompts | `00` ~ `18` | 19 |
| management | `PHASE_STATUS` / `PHASE_DEPENDENCIES` / `CHANGELOG` / `HANDOFF_TEMPLATE` / `DECISION_LOG` / `INITIALIZATION_CHECK` / `PHASE00_REMEDIATION` / `INITIALIZATION_REPORT_R1` | 8 |
| scripts | `check_consistency.ps1` | 1 |
| 目录 | `client/`、`backend/`、`deploy/`、`tests/`、`writeups/` | 5 |

## 9. 验收标准

1. §8 全部文件存在且非空。
2. PROJECT_PLAN 覆盖 20 个章节；AGENTS 覆盖 15 个章节。
3. 19 份提示词均含 17 段统一结构（§0 开卷确认 + 阶段编号/名称/目标/前置依赖/必读文档/执行任务/允许范围/禁止范围/技术约束/交付文件/验收标准/测试要求/人工确认/失败处理/完成条件/交接要求）。
4. 阶段名称与依赖在 PROJECT_PLAN、PHASE_DEPENDENCIES、各提示词、PHASE_STATUS 四处一致。
5. 无 U+FFFD 乱码或截断；所有交叉引用指向真实存在的文件。
6. ADR-001 对 PostgreSQL 与 MySQL 给出多维度比较与结论（状态 Accepted）。
7. 未创建任何业务代码文件；Git 无 remote。
8. `scripts/check_consistency.ps1` 全部检查项通过（输出归档到 `management/INITIALIZATION_CHECK.md`）。

## 10. 测试要求

```powershell
# 1. 文件存在性与数量
pwsh -File scripts/check_consistency.ps1

# 2. 乱码扫描
Get-ChildItem -Recurse -Include *.md | ForEach-Object {
  $c = Get-Content $_ -Raw -Encoding UTF8
  if ($c -match [char]0xFFFD) { "BAD: $($_.FullName)" }
}

# 3. 阶段名一致性
Select-String -Path docs/PROJECT_PLAN.md,management/PHASE_STATUS.md -Pattern "PHASE-\d\d"

# 4. Git 状态
git status --short
git remote -v      # 必须为空
```

## 11. 人工确认事项

1. 是否批准文档基线进入 PHASE-01。
2. Q-08 / D-03：Android `applicationId` 与 Windows Publisher Identity（**PHASE-06 硬门前必须给出**）。
3. Q-11：单设备多账号切换策略（PHASE-09 前）。
4. Q-12：官方 API 域名（PHASE-18 前）。
5. 是否同意 PHASE-00-R1 的整改结论（见 `management/INITIALIZATION_REPORT_R1.md`）。

## 12. 失败处理要求

- 若某文档无法覆盖要求章节：不得删减要求，改为"占位 + 在 OPEN_QUESTIONS 登记"，并在报告"未完成项"列出。
- 若写入时出现编码损坏：立即重写该文件并校验，不得保留损坏版本。
- 若发现与既有文件冲突：不得覆盖，登记冲突并请求人工裁定。
- 若 Git 不可用：建立可恢复的整改前快照（目录复制 + 清单哈希）。
- **不得把"移到后续阶段"标记为"已修复"**。

## 13. 阶段完成条件

- §9 验收标准全部满足。
- 机械检查报告与最终报告已输出。
- `management/PHASE_STATUS.md` 中 PHASE-00 状态为 `REVIEW_REQUIRED`（若存在未修复 B/E 类问题）或 `COMPLETED`（仅人工可写）。

## 14. 下一阶段交接要求

- 必须停止，不得自动进入 PHASE-01。
- 交接单需列明：所有待确认项、文档之间的显式依赖、下一阶段必读清单。
- 人工批准后，由人工发起 PHASE-01。
