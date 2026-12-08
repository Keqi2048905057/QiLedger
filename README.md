# Ledger

Android + Windows 跨平台个人财务记账软件。**离线优先**，本地记账，云端可选同步，双端双向一致。

| 项目 | 内容 |
| --- | --- |
| 当前阶段 | **PHASE-00 项目管理初始化（待人工审核）** |
| 下一步 | 人工阅读文档 → 回复确认事项 → 批准后启动 PHASE-01 |
| 技术栈 | Flutter/Dart/Riverpod/GoRouter/Drift/Dio/fl_chart + FastAPI/SQLAlchemy/Alembic/PostgreSQL（待确认） |
| 代码状态 | 本轮**不包含**业务代码，仅建立工程管理体系 |

---

## 1. 30 秒了解项目

- **是什么**：一个人用的记账 App，手机和电脑都能用，断网照常记账，联网后自动同步。
- **不做什么**：不做企业财务、不做银行直连、不做多用户协作（MVP）。
- **核心技术挑战**：① 两端逻辑同源 ② 离线写入 + 云端一致性（Outbox/幂等/版本/冲突）③ 严谨的账务规则（转账/退款/信用卡）。

## 2. 当前进度

见 `management/PHASE_STATUS.md`。概要：

| 阶段 | 状态 |
| --- | --- |
| PHASE-00 项目管理初始化 | IN_PROGRESS（本轮交付，等待审核） |
| PHASE-01 ~ PHASE-18 | NOT_STARTED |

## 3. 如何阅读本项目

建议顺序（**不要跳过**）：

1. `AGENTS.md` —— 所有 Agent 的强制规则（技术栈约束、命名、测试、禁止事项）。
2. `docs/PROJECT_PLAN.md` —— 项目总规划：目标、范围、路线图、依赖、验收。
3. `docs/PRD.md` —— 功能与用户流程。
4. `docs/ARCHITECTURE.md` —— 分层与模块边界。
5. `docs/DATABASE.md` + `docs/ER_DIAGRAM.md` —— 数据模型。
6. `docs/ACCOUNTING_RULES.md` —— 账务计算的唯一权威。
7. `docs/API_SPEC.md` + `docs/SYNC_PROTOCOL.md` —— 接口与同步。
8. `docs/UI_UX_SPEC.md` + `docs/UI_COMPONENTS.md` —— 界面规范。
9. `docs/SECURITY.md` + `docs/TEST_PLAN.md` —— 安全与测试。
10. `docs/OPEN_QUESTIONS.md` —— **当前未决事项**（阅读后请回复）。

## 4. 如何按阶段执行

```text
1. 打开 management/PHASE_STATUS.md，确认目标阶段的前置阶段均为 COMPLETED
2. 打开 prompts/<编号>_<名称>.md，完整阅读其中的"必读文档"清单
3. 执行该阶段范围内的任务
4. 运行该阶段"测试要求"中的命令，保留输出
5. 更新 management/PHASE_STATUS.md、CHANGELOG.md，填写 HANDOFF_TEMPLATE.md
6. 停止，等待人工审核；未获批准不得进入下一阶段
```

## 5. 目录结构

```text
Ledger/
├── AGENTS.md                 项目长期执行规则
├── README.md                 本文件
├── docs/                     设计文档（权威来源）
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
├── prompts/                  18 份阶段提示词（00-18）
├── management/               项目台账
│   ├── PHASE_STATUS.md       阶段状态
│   ├── PHASE_DEPENDENCIES.md 依赖矩阵
│   ├── CHANGELOG.md          变更日志
│   ├── HANDOFF_TEMPLATE.md   交接单模板
│   ├── DECISION_LOG.md       人工决策记录
│   └── INITIALIZATION_CHECK.md PHASE-00 检查报告
├── client/                   Flutter 客户端（apps / packages / assets / build）
├── backend/                  FastAPI 服务端（app / tests / migrations）
├── deploy/                   Docker / Nginx / 脚本 / env 模板
├── tests/                    跨端集成、契约、E2E
└── writeups/                 过程记录（非交付物）
```

## 6. 快速开始（未来开发者）

```bash
# 客户端（PHASE-06 之后才有可运行工程）
cd client/apps/ledger_app
flutter pub get
flutter run -d windows        # 或 -d <android-device>
flutter test

# 服务端（PHASE-13 之后才有可运行服务）
cd backend
python -m venv .venv && . .venv/Scripts/activate   # Windows
pip install -e ".[dev]"
alembic upgrade head
uvicorn app.main:app --reload
pytest -q
```

> 现阶段（PHASE-00）这些命令尚不可用：代码目录为空占位，符合"本轮不开发业务代码"的约束。

## 7. 文档约定的标记

| 标记 | 含义 |
| --- | --- |
| `[已确认]` | 来自发起人明确指令，不可擅自更改 |
| `[建议-待确认]` | 架构提出，需人工确认后才能视为冻结 |
| `[待定]` | 尚无法决定，登记在 OPEN_QUESTIONS.md |
| `[不做]` | 明确排除（至少 MVP 不做） |

## 8. 本轮（PHASE-00）交付边界

已完成：目录结构、全部设计文档、18 份阶段提示词、项目管理台账。

未开始（且本轮禁止）：Flutter 页面、FastAPI 接口、业务数据库、任何业务代码、任何后端服务启动。