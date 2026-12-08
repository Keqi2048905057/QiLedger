# Ledger

Android + Windows 跨平台个人财务记账软件。**离线优先**，匿名可记账，云端可选同步，双端双向一致。

| 项目 | 内容 |
| --- | --- |
| 当前阶段 | **PHASE-01 产品需求确认 — REVIEW_REQUIRED（2026-12-08 交付，待签字）** |
| 下一步 | 等待发起人审核 PRD v1.2 并签字（Q-23）；未签字不进入 PHASE-02 |
| 技术栈 | Flutter/Dart/Riverpod/GoRouter/Drift/Dio/fl_chart/timezone + FastAPI/SQLAlchemy/Alembic/**PostgreSQL 16** |
| 代码状态 | 仍**不包含**业务代码；PHASE-01 只交付产品需求文档 |

---

## 1. 30 秒了解项目

- **是什么**：一个人用的记账 App，手机和电脑都能用，断网照常记账，联网后自动同步。
- **不做什么**：不做企业财务、不做银行直连、不做多用户协作（MVP）。
- **核心技术挑战**：① 两端逻辑同源（规则文档单一 + 双端实现 + 共享夹具）② 离线写入 + 云端一致性（Outbox/幂等/版本/三向合并）③ 严谨的账务规则（转账/退款/信用卡还款/净资产）。

## 2. 当前进度

见 `management/PHASE_STATUS.md`。概要：

| 阶段 | 状态 |
| --- | --- |
| PHASE-00 项目管理初始化 | **COMPLETED**（2026-12-08 最终验收通过） |
| PHASE-01 产品需求确认 | **REVIEW_REQUIRED**（PRD v1.2 已交付，待发起人签字） |
| PHASE-02 ~ PHASE-18 | NOT_STARTED（共 19 个阶段） |

## 3. 如何阅读本项目

建议顺序（**不要跳过**）：

1. `AGENTS.md` —— 所有 Agent 的强制规则（§0 开场动作、技术栈、命名、测试、状态机）。
2. `docs/PROJECT_PLAN.md` —— 总规划：目标、范围、路线图、依赖、验收。
3. `docs/PRD.md` —— 功能与用户流程（含 FR-13 还款、FR-14 匿名合并）。
4. `docs/ARCHITECTURE.md` —— 分层与模块边界。
5. `docs/DATABASE.md` + `docs/ER_DIAGRAM.md` —— 数据模型（含本地日期锚点、双版本列）。
6. `docs/ACCOUNTING_RULES.md` —— 账务计算的唯一权威。
7. `docs/API_SPEC.md` + `docs/SYNC_PROTOCOL.md` —— 接口与同步协议（报文完整可执行）。
8. `docs/UI_UX_SPEC.md` + `docs/UI_COMPONENTS.md` —— 界面规范与 21 页页面清单。
9. `docs/SECURITY.md` + `docs/TEST_PLAN.md` —— 安全与测试。
10. `docs/OPEN_QUESTIONS.md` —— 未决事项（阅读后请回复）。
11. `management/` —— 台账（状态、依赖、变更、决策、交接、整改记录）。

## 4. 如何按阶段执行

```text
1. 打开 management/PHASE_STATUS.md，确认目标阶段的前置阶段均为 COMPLETED
2. 打开 prompts/<编号>_<名称>.md，完整阅读其中"必读文档"清单（不是只看提示词）
3. 执行该阶段范围内的任务
4. 实际运行该阶段"测试要求"中的命令，保留输出
5. 更新 PHASE_STATUS.md、CHANGELOG.md，填完 HANDOFF_TEMPLATE.md
6. 停止，等待人工审核；未获批准不得进入下一阶段
```

## 5. 目录结构

```text
Ledger/
├── AGENTS.md                 项目长期执行规则
├── README.md                 本文件
├── .gitignore                忽略密钥/构建产物/本地数据库
├── docs/                     设计文档（权威来源，15 份 markdown）
│   ├── PROJECT_PLAN.md       总规划
│   ├── PRD.md                产品需求
│   ├── ARCHITECTURE.md       系统架构
│   ├── DATABASE.md           数据库设计
│   ├── ACCOUNTING_RULES.md   账务规则
│   ├── API_SPEC.md           API 契约
│   ├── SYNC_PROTOCOL.md      同步协议
│   ├── UI_UX_SPEC.md         UI/UX 规范
│   ├── UI_COMPONENTS.md      组件规范
│   ├── SECURITY.md           安全设计
│   ├── TEST_PLAN.md          测试计划
│   ├── ER_DIAGRAM.md         ER 图
│   ├── OPEN_QUESTIONS.md     待确认事项
│   ├── GLOSSARY.md           术语表
│   └── decisions/
│       └── ADR-001-TECH-STACK.md
├── prompts/                  19 份阶段提示词（00-18，统一 17 段结构）
├── management/               项目台账
│   ├── PHASE_STATUS.md
│   ├── PHASE_DEPENDENCIES.md
│   ├── CHANGELOG.md
│   ├── HANDOFF_TEMPLATE.md
│   ├── DECISION_LOG.md
│   ├── INITIALIZATION_CHECK.md         机械检查报告
│   ├── PHASE00_REMEDIATION.md          B/E 类整改记录
│   ├── INITIALIZATION_REPORT_R1.md     R1 整改总报告
│   ├── PHASE00_FINAL_ACCEPTANCE.md     PHASE-00 最终验收确认
│   ├── remediation/                    分级与落点明细
│   └── reviews/phase-00/               原始审查报告归档索引 + F 类映射
├── scripts/                  一致性检查脚本
├── client/                   Flutter monorepo（pub workspace 根 + apps + packages）
├── backend/                  FastAPI 服务端（app / alembic / tests）
├── deploy/                   Docker / Nginx / 脚本 / env 模板
├── tests/                    跨端契约、E2E、共享夹具
└── writeups/                 过程记录（非交付物）
```

## 6. 快速开始（未来开发者）

```bash
# 客户端（PHASE-06 之后才有可运行工程）
cd client && flutter pub get
cd client/apps/ledger_app && flutter run -d windows    # 或 -d <android-device>
cd client/packages/ledger_domain && dart test

# 服务端（PHASE-13 之后才有可运行服务）
cd backend
python -m venv .venv && . .venv/Scripts/activate       # Windows
pip install -e ".[dev]"
alembic upgrade head
uvicorn app.main:app --reload
python -m pytest -q
```

> 现阶段（PHASE-00）这些命令尚不可用：代码目录为空占位，符合"本轮不开发业务代码"的约束。

## 7. 文档约定的标记

| 标记 | 含义 |
| --- | --- |
| `[已确认]` | 来自发起人明确指令，不可擅自更改 |
| `[建议-待确认]` | 架构提出，需人工确认后才能视为冻结 |
| `[待定]` | 尚无法决定，登记在 OPEN_QUESTIONS.md |
| `[不做]` | 明确排除（并注明去向 P1/P2/P3） |

## 8. 本轮（PHASE-00 / PHASE-00-R1）交付边界

已完成：目录结构、15 份设计文档、19 份阶段提示词、项目台账、**PHASE-00-R1 系统性整改与机械复验**、**PHASE-00 最终验收（COMPLETED）**。

未开始（且当前禁止）：Flutter 页面、FastAPI 接口、业务数据库、任何业务代码、任何后端服务启动。PHASE-01 已于 2026-12-08 启动并交付 PRD v1.2；PHASE-02 必须由发起人在 PRD 签字后明确启动。