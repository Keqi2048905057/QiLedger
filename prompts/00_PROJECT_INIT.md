# PHASE-00 项目管理初始化

| 字段 | 内容 |
| --- | --- |
| 阶段编号 | PHASE-00 |
| 阶段名称 | 项目管理初始化（工程管理体系建立） |
| 阶段类型 | 管理 |
| 前置依赖 | 无 |
| 本轮执行者 | 首席架构师 / 项目技术负责人 |

---

## 1. 阶段目标

1. 建立完整、可执行、可持续维护的工程管理体系，使后续 Agent **不依赖聊天记忆**即可按文档执行。
2. 产出产品规划、技术设计、阶段提示词、状态台账四类工件。
3. 明确所有"已确认决策"与"待确认建议"，禁止把未确认方案写成冻结结论。
4. 划定本轮禁止事项：不写业务代码、不建库、不起服务。

## 2. 前置依赖

无。本阶段是项目起点。

## 3. 必读文档

- 发起人提供的《Ledger 项目初始化总任务》原文。
- 外部事实核对：Drift 原生平台文档（https://drift.simonbinder.eu/platforms/vm/）确认 Drift >= 2.32 原生平台无需 `sqlite3_flutter_libs`。

## 4. 详细执行任务

| 序号 | 任务 | 产出 |
| --- | --- | --- |
| T-00-1 | 检查工作目录，确认是否已有文件、AGENTS、README、代码 | 目录状态报告 |
| T-00-2 | 复用整合已有内容，发现冲突登记 | OPEN_QUESTIONS §2 |
| T-00-3 | 创建目录结构（docs/prompts/management/client/backend/deploy/tests/writeups） | 目录树 |
| T-00-4 | 编写 PROJECT_PLAN（20 项要求全覆盖） | docs/PROJECT_PLAN.md |
| T-00-5 | 编写 PRD（功能、流程、异常、验收） | docs/PRD.md |
| T-00-6 | 编写 ARCHITECTURE（客户端/后端/数据/同步/基础设施） | docs/ARCHITECTURE.md |
| T-00-7 | 编写 DATABASE + ER_DIAGRAM | docs/DATABASE.md、docs/ER_DIAGRAM.md |
| T-00-8 | 编写 ACCOUNTING_RULES（含 8 条不变量） | docs/ACCOUNTING_RULES.md |
| T-00-9 | 编写 API_SPEC（端点/错误码/分页/幂等） | docs/API_SPEC.md |
| T-00-10 | 编写 SYNC_PROTOCOL（Outbox/游标/幂等/冲突/删除传播/首次同步/恢复） | docs/SYNC_PROTOCOL.md |
| T-00-11 | 编写 UI_UX_SPEC + UI_COMPONENTS（含令牌与四态） | docs/UI_UX_SPEC.md、docs/UI_COMPONENTS.md |
| T-00-12 | 编写 SECURITY + TEST_PLAN | docs/SECURITY.md、docs/TEST_PLAN.md |
| T-00-13 | 编写 ADR-001（PostgreSQL vs MySQL 完整比较并给出结论） | docs/decisions/ADR-001-TECH-STACK.md |
| T-00-14 | 编写 OPEN_QUESTIONS + GLOSSARY | docs/OPEN_QUESTIONS.md、docs/GLOSSARY.md |
| T-00-15 | 编写 AGENTS.md（14 个必备章节） | AGENTS.md |
| T-00-16 | 编写 README.md | README.md |
| T-00-17 | 编写 19 份阶段提示词（00–18），统一 15 段结构 | prompts/*.md |
| T-00-18 | 编写台账（PHASE_STATUS、PHASE_DEPENDENCIES、CHANGELOG、HANDOFF_TEMPLATE、DECISION_LOG） | management/*.md |
| T-00-19 | 一致性校验（存在性、依赖、交叉引用、乱码扫描） | 最终报告第 6 节 |
| T-00-20 | 输出最终初始化报告并停止 | 本轮回复 |

## 5. 允许修改范围

- 仓库根：`AGENTS.md`、`README.md`、`docs/**`、`prompts/**`、`management/**`。
- 创建空目录与 `.gitkeep`：`client/**`、`backend/**`、`deploy/**`、`tests/**`、`writeups/**`。

## 6. 禁止修改范围

1. 不得创建任何 Flutter 业务页面、FastAPI 业务接口。
2. 不得创建数据库实例、迁移脚本、模型代码。
3. 不得启动任何后端服务。
4. 不得创建 `pubspec.yaml` / `pyproject.toml` 等工程依赖文件（属 PHASE-06）。
5. 不得执行 `git commit` / `git push`（本轮未初始化 Git 仓库）。

## 7. 技术约束

- 金额整数最小单位；UUID 标识；Offline-first；软删除；Outbox 同步。
- 文档中的一切"待确认"必须显式标注，不得伪装成结论。
- 文档之间必须交叉引用，形成可追溯的链路。

## 8. 预期交付文件

| 文件 | 用途 |
| --- | --- |
| AGENTS.md | 长期执行规则 |
| README.md | 入口与导航 |
| docs/PROJECT_PLAN.md | 总规划 |
| docs/PRD.md | 产品需求 |
| docs/ARCHITECTURE.md | 架构设计 |
| docs/DATABASE.md | 数据库设计 |
| docs/ACCOUNTING_RULES.md | 账务规则 |
| docs/API_SPEC.md | API 契约 |
| docs/SYNC_PROTOCOL.md | 同步协议 |
| docs/UI_UX_SPEC.md | 交互规范 |
| docs/UI_COMPONENTS.md | 组件规范 |
| docs/SECURITY.md | 安全设计 |
| docs/TEST_PLAN.md | 测试计划 |
| docs/ER_DIAGRAM.md | ER 图 |
| docs/OPEN_QUESTIONS.md | 待确认事项 |
| docs/GLOSSARY.md | 术语表 |
| docs/decisions/ADR-001-TECH-STACK.md | 技术栈与数据库选型 |
| prompts/00 ~ 18（19 份） | 阶段提示词 |
| management/PHASE_STATUS.md 等 5 份 | 台账 |

## 9. 验收标准

1. 上述文件全部存在且非空（> 3KB 或结构完整）。
2. PROJECT_PLAN 覆盖任务书要求的 20 个章节。
3. AGENTS.md 覆盖任务书要求的 13 个章节。
4. 19 份阶段提示词均包含 15 段统一结构（阶段编号/名称/目标/前置依赖/必读文档/执行任务/允许范围/禁止范围/技术约束/交付文件/验收标准/测试要求/人工确认/失败处理/完成条件/交接要求）。
5. 阶段名称与依赖在 PROJECT_PLAN、PHASE_DEPENDENCIES、各提示词、PHASE_STATUS 四处一致。
6. 无 U+FFFD 乱码或截断段落。
7. ADR-001 对 PostgreSQL 与 MySQL 给出多维度比较与结论（状态为 Proposed）。
8. 未创建任何业务代码文件。

## 10. 测试要求

```powershell
# 1. 文件存在性检查（PowerShell）
$expected = @("AGENTS.md","README.md","docs/PROJECT_PLAN.md", ...)   # 见报告清单
$expected | ForEach-Object { [pscustomobject]@{ Path=$_; Exists=(Test-Path $_) } }

# 2. 乱码扫描
Get-ChildItem -Recurse -Include *.md | ForEach-Object {
  $c = Get-Content $_ -Raw -Encoding UTF8
  if ($c -match [char]0xFFFD) { "BAD: $($_.FullName)" }
}

# 3. 阶段名一致性（人工/脚本比对）
Select-String -Path docs/PROJECT_PLAN.md,management/PHASE_STATUS.md -Pattern "PHASE-\d\d"
```

## 11. 人工确认事项

1. 是否批准文档基线进入 PHASE-01。
2. Q-01 主数据库（PostgreSQL）是否确认。
3. Q-07 金额冲突策略是否确认。
4. Q-08 包名与应用名。

## 12. 失败处理要求

- 若某文档无法覆盖要求章节：不得删减要求，改为"占位 + 在 OPEN_QUESTIONS 登记"，并在最终报告"未完成项"中列出。
- 若写入时出现编码损坏：立即重写该文件并校验，不得保留损坏版本。
- 若发现与既有文件冲突：不得覆盖，登记冲突并请求人工裁定。

## 13. 阶段完成条件

- 第 9 节验收标准全部满足。
- 最终报告已输出，包含目录、文档用途、18 阶段概要、未决事项、一致性结论、下一步建议。
- `management/PHASE_STATUS.md` 中 PHASE-00 状态为 `REVIEW_REQUIRED`。

## 14. 下一阶段交接要求

- 必须停止，不得自动进入 PHASE-01。
- 交接单需列明：所有待确认项、文档之间的显式依赖、Agetn 下一阶段必读清单。
- 人工批准后，由人工发起 PHASE-01。