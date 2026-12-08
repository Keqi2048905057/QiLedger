# 人工决策记录（DECISION_LOG）

> 只记录**人工确认**的决策。Agent 的提案不算决策，必须在此登记"决策人 + 日期 + 结论"后才生效。

| ID | 日期 | 决策人 | 主题 | 结论 | 影响的文档/阶段 | 备注 |
| --- | --- | --- | --- | --- | --- | --- |
| D-00 | 2026-12-08 | 发起人 | 项目定位 | Android + Windows 跨平台个人记账，Flutter + FastAPI | 全部 | 初始指令 |
| D-01 | 2026-12-08 | 发起人 | 技术栈锁定 | Flutter/Dart/Riverpod/GoRouter/SQLite+Drift/Dio/fl_chart；Python/FastAPI/SQLAlchemy/Alembic；Docker/Nginx | AGENTS.md §2 | 初始指令 |
| D-02 | 2026-12-08 | 发起人 | 数据隔离 | 客户端本地库独立，云端只经 API；禁止 P2P 共享数据库文件 | ARCHITECTURE A-03 | 初始指令 |
| D-03 | 2026-12-08 | 发起人 | 金额与标识 | 金额整数最小单位；UUID 跨设备标识 | DATABASE、ACCOUNTING_RULES | 初始指令 |
| D-04 | 2026-12-08 | 发起人 | 同步要求 | 必须设计 Outbox、增量同步、幂等、版本检测、冲突处理 | SYNC_PROTOCOL | 初始指令 |
| D-05 | 2026-12-08 | 发起人 | 本轮范围 | 仅文档与规划，禁止业务代码 | 全项目 | 初始指令 |
| D-06 | 待定 | 发起人 | 主数据库 | PostgreSQL（待确认） | ADR-001、DATABASE、PHASE-03 | OPEN_QUESTIONS Q-01 |
| D-07 | 待定 | 发起人 | 冲突策略 | 金额字段是否允许自动 LWW（待确认） | SYNC_PROTOCOL、PHASE-04 | OPEN_QUESTIONS Q-07 |
| D-08 | 待定 | 发起人 | 包名与发布者 | 待确认 | PHASE-06 | OPEN_QUESTIONS Q-08 |

## 登记格式

```text
| D-XX | YYYY-MM-DD | 姓名 | 主题 | 结论（一句话，可执行） | 影响范围 | 关联 OPEN_QUESTIONS 编号 |
```