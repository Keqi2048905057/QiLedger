# 变更日志（CHANGELOG）

格式参考 Keep a Changelog；阶段条目由执行 Agent 追加，不得删改历史条目。

---

## [Unreleased]

### 2026-12-08 · PHASE-00 项目管理初始化

**新增**

- 工程管理骨架：`docs/`、`prompts/`、`management/`、`client/`、`backend/`、`deploy/`、`tests/`、`writeups/`。
- 根文件：`AGENTS.md`（长期执行规则）、`README.md`（入口）。
- 设计文档 15 份：PROJECT_PLAN、PRD、ARCHITECTURE、DATABASE、ACCOUNTING_RULES、API_SPEC、SYNC_PROTOCOL、UI_UX_SPEC、UI_COMPONENTS、SECURITY、TEST_PLAN、ER_DIAGRAM、OPEN_QUESTIONS、GLOSSARY、ADR-001。
- 阶段提示词 19 份：`prompts/00_PROJECT_INIT.md` ~ `prompts/18_RELEASE_DEPLOYMENT.md`。
- 项目台账 5 份：PHASE_STATUS、PHASE_DEPENDENCIES、CHANGELOG、HANDOFF_TEMPLATE、DECISION_LOG。

**决策**

- 记账金额统一为整数最小单位（分），余额为派生值。
- 同步采用 Outbox + 增量游标 + 幂等键 + 版本检测 + 冲突留痕。
- 客户端数据与云端数据物理隔离（各自 SQLite / PostgreSQL）。
- 主数据库建议 PostgreSQL 16，状态为 Proposed，待人工确认。

**未包含（本轮明确不做）**

- 任何 Flutter 业务代码、FastAPI 业务接口、数据库实例、服务启动。

---

## 记录规范

每条条目必须包含：日期、阶段编号、变更类型（新增/修改/修复/删除/决策）、影响的文件、测试证据链接。