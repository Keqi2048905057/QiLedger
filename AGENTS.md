# AGENTS.md —— Ledger 项目长期执行规则

> 本文件对本项目内**所有** AI Agent（Codex、Claude、DSH 等）具有强制约束力。
> 任何 Agent 在修改代码或文档之前，必须完整阅读本文件，并阅读当前阶段提示词中列出的"必读文档"。
> 本文件的修改必须由项目发起人确认。

---

## 1. 项目介绍

| 项 | 内容 |
| --- | --- |
| 名称 | Ledger |
| 定位 | Android + Windows 跨平台个人财务记账软件 |
| 核心特性 | 离线优先、本地记账、云端同步、双端双向同步 |
| 客户端 | Flutter / Dart / Riverpod / GoRouter / SQLite+Drift / Dio / fl_chart |
| 服务端 | Python / FastAPI / SQLAlchemy / Alembic / PostgreSQL（待 ADR-001 确认）/ Docker |
| 文档入口 | `README.md` -> `docs/PROJECT_PLAN.md` -> 当前阶段 `prompts/XX_*.md` |

**工作目录**：仓库根目录（包含本文件的目录）。所有路径都以仓库根为基准。

## 2. 技术栈约束

### 2.1 已确认技术栈（不得擅自更换）

Flutter、Dart、Riverpod、GoRouter、SQLite + Drift、Dio、fl_chart、Python、FastAPI、SQLAlchemy、Alembic、Docker、Docker Compose、Nginx、Pytest、flutter_test、Apifox、Git。

### 2.2 待评审技术栈（必须走 ADR）

- 主数据库（PostgreSQL 或 MySQL）—— 见 `docs/decisions/ADR-001-TECH-STACK.md`。
- 数据库加密方案（SQLCipher）、认证令牌实现细节、Windows 分发形态。

### 2.3 禁止事项（技术）

1. 不得为了"技术新颖性"引入新依赖；新增依赖必须回答："它解决了哪个已证实的、当前无法用现有栈解决的问题？"
2. 禁止引入：GraphQL、gRPC、Kafka/MQ、Kubernetes、微服务拆分、CRDT 库、NoSQL 主存储、WebSocket 实时同步（MVP）。
3. 禁止用 `double`/`float` 存储或计算金额。
4. 禁止手机与 PC 共享同一个数据库文件。
5. 禁止客户端直接访问云数据库。
6. 禁止未经评审替换框架、ORM、状态管理方案。

## 3. 代码架构原则

| ID | 原则 | 细则 |
| --- | --- | --- |
| A-01 | 分层依赖单向 | presentation -> application -> domain；data 实现 domain 接口；domain 不依赖任何外部库 |
| A-02 | 账务逻辑唯一 | 账务计算只在 `packages/ledger_domain`；UI 与服务端不得复制实现 |
| A-03 | 离线优先 | 所有读取先读本地；所有写入先落本地事务 |
| A-04 | 事务边界明确 | 业务写入 + Outbox 入队必须同一事务 |
| A-05 | 依赖注入 | Riverpod 提供依赖；禁止 widget 内部 `new` 数据库或 HTTP 客户端 |
| A-06 | 不可变模型 | 领域实体为不可变对象，变更返回新实例 |
| A-07 | 显式错误 | 使用 Result/Either 或自定义异常类型；禁止吞异常 |
| A-08 | 平台差异集中 | `Platform.isAndroid` 只允许出现在 `lib/platform/` 与 `layout/` |
| A-09 | 小步提交 | 每个任务一个可验证的改动；不把多个阶段混在一次性改动中 |

模块依赖矩阵见 `docs/ARCHITECTURE.md` 第 6 节，违反即为缺陷。

**强制动作**：任何 Agent 在改动代码前必须先读取 `docs/ARCHITECTURE.md` §6 依赖矩阵，并在交接单中声明改动是否触及跨界依赖。

## 4. 命名规范

| 类别 | 规范 | 示例 |
| --- | --- | --- |
| Dart 文件 | snake_case | `transaction_form.dart` |
| Dart 类 | UpperCamelCase | `TransactionRepository` |
| Dart 变量/方法 | lowerCamelCase | `amountMinor`、`calculateBalance` |
| Dart 常量 | lowerCamelCase（`static const`）/ 枚举值 lowerCamelCase | `defaultCurrency`、`AccountKind.creditCard` |
| Python 模块 | snake_case | `sync_service.py` |
| Python 类 | UpperCamelCase | `SyncService` |
| Python 函数 | snake_case | `apply_push_batch` |
| 数据库表 | 复数 snake_case | `transactions` |
| 数据库字段 | snake_case，金额 `*_minor` | `amount_minor` |
| 布尔字段 | `is_` / `has_` 前缀 | `is_archived` |
| 时间字段 | `*_at` | `occurred_at` |
| API 路径 | 复数 kebab 或 snake 统一（本项目用复数 + 下划线字段名） | `/transactions`、`/sync/push` |
| JSON 字段 | snake_case | `client_op_id` |
| 环境变量 | 大写 snake | `JWT_SECRET` |
| 测试文件 | `*_test.dart` / `test_*.py` | `accounting_engine_test.dart` |
| 分支名 | `phase-<NN>/<short-desc>` | `phase-08/accounting-engine` |

**禁止**：拼音命名、缩写除公认（`id`、`url`、`db`、`api`）外不使用、同一概念多种英文名（如 `bill` 与 `transaction` 混用）。

## 5. 文件和模块职责

```
AGENTS.md               项目长期执行规则（本文件）
README.md               入口说明、当前阶段、快速开始
docs/                   设计文档（权威来源，代码不得与之冲突）
docs/decisions/         ADR（架构决策记录）
prompts/                阶段提示词（每阶段一个，Agent 的执行入口）
management/             项目台账（阶段状态、变更日志、交接单、决策记录）
client/apps/ledger_app/ 唯一可运行 Flutter 应用
client/packages/        共享包：ledger_domain / ledger_data / ledger_ui
backend/app/            FastAPI 应用（api/models/schemas/services/core/repositories）
backend/alembic/        数据库迁移
deploy/                 Docker / Nginx / 部署脚本 / env 模板
tests/                  跨端集成、契约、E2E 测试与 fixtures
writeups/               过程记录（研究笔记、阶段报告），不属于交付物
```

**规则**

1. 新文件必须落在职责对应的目录；不得在仓库根新建散落的代码文件。
2. 测试与被测代码同包（Dart）或 `backend/tests`（Python）。
3. `writeups/` 内的内容不作为验收依据。

## 6. 数据库开发规范

1. 先改 `docs/DATABASE.md` 与 `docs/ER_DIAGRAM.md`，再改代码。
2. 服务端所有变更通过 Alembic revision；禁止直接改库。
3. 客户端 Drift 变更必须提升 `schemaVersion` 并编写 `onUpgrade` 迁移。
4. 所有唯一约束必须配合软删除（部分唯一索引或等价写法）。
5. 禁止物理删除业务数据（除保留期清理任务）。
6. 查询必须参数化；禁止字符串拼接 SQL。
7. 所有列表查询必须有索引支撑；新增查询需在文档记录使用的索引。
8. 金额列一律 `BIGINT`/`INTEGER`（分），时间一律 UTC。
9. 迁移脚本必须可重复执行于空库与老库，且提供 `downgrade`。

## 7. 账务计算规范

1. 唯一权威：`docs/ACCOUNTING_RULES.md`。
2. 余额是派生值：不得写入"结算后余额"作为真值。
3. 金额一律整数最小单位；禁止浮点。
4. 退款必须关联原交易，累计不超过原额。
5. 转账不改变净资产；手续费独立计为支出。
6. 信用卡为负债账户，余额为负表示欠款；禁止从信用卡转出。
7. 软删除的记录不参与任何计算。
8. 任何新账务规则必须先在 ACCOUNTING_RULES 落文档，再写测试，再写实现（测试先行）。

## 8. 安全规范

1. 所有业务接口强制用户域隔离，`user_id` 只来自令牌。
2. 跨用户访问统一返回 404。
3. 密码使用 Argon2id；禁止明文/可逆存储。
4. Refresh Token 旋转、可撤销、落库存哈希。
5. 密钥只经环境变量注入，禁止硬编码、禁止入库。
6. 日志不得记录金额、备注原文、令牌、密码。
7. 客户端令牌只存平台安全存储。
8. 备份文件必须带摘要校验。
9. 新增任何"外部输入"处理都必须在 PR 描述中列出校验点。

## 9. 测试规范

1. 测试先行：账务规则、同步协议、API 契约三类必须有测试后再实现（或同一提交内）。
2. 每个阶段交付必须运行本文档所在阶段提示词中列出的测试命令，并附输出摘要。
3. 不允许用"跳过测试"的方式通过验收；如环境缺失，必须记录阻塞原因并标记 `BLOCKED`。
4. 覆盖率门槛见 `docs/TEST_PLAN.md` 第 2 节，低于门槛不得标记阶段完成。
5. 禁止修改测试来迁就错误实现；应先判断是测试错还是实现错，并在交接单记录判断依据。
6. 每个修复的缺陷必须补一条回归测试。

## 10. 文档更新规范

| 变更类型 | 必须更新的文档 |
| --- | --- |
| 数据表/字段 | `docs/DATABASE.md`、`docs/ER_DIAGRAM.md` |
| API 端点/字段/错误码 | `docs/API_SPEC.md` |
| 同步行为 | `docs/SYNC_PROTOCOL.md` |
| 账务规则 | `docs/ACCOUNTING_RULES.md` |
| UI 结构/组件/令牌 | `docs/UI_UX_SPEC.md`、`docs/UI_COMPONENTS.md` |
| 架构/依赖方向 | `docs/ARCHITECTURE.md`，必要时新增 ADR |
| 安全策略 | `docs/SECURITY.md` |
| 测试策略 | `docs/TEST_PLAN.md` |
| 阶段进度 | `management/PHASE_STATUS.md` |
| 每次交付 | `management/CHANGELOG.md` + 交接单 |
| 重要技术决策 | `docs/decisions/ADR-XXX-*.md` + `management/DECISION_LOG.md` |

**规则**：文档与代码不一致时，**以文档为准**：要么改代码，要么先改文档并说明理由。

## 11. 阶段执行规范

1. 每轮只执行**一个**阶段，且必须是 `prompts/` 中对应的提示词。
2. 开始前：读取 `AGENTS.md`、`management/PHASE_STATUS.md`、当前阶段提示词及其"必读文档"清单。
3. 开始前：确认前置阶段在 `PHASE_STATUS.md` 中为 `COMPLETED`。
4. 执行中：不越界（不实现后续阶段的功能，不顺带重构无关模块）。
5. 结束时：更新 `PHASE_STATUS.md`（状态、交付文件、测试情况、未解决问题），写 `CHANGELOG.md` 条目与交接单。
6. 状态只能按第 12 节的状态机流转。

## 12. 人工确认机制

以下情形**必须**停止并等待人工确认（标记 `REVIEW_REQUIRED`）：

| 触发 | 说明 |
| --- | --- |
| 引入新依赖 | 任何 `pubspec.yaml` / `pyproject.toml` 新增依赖 |
| 更改技术栈 | 任何在第 2 节之外的技术选择 |
| 修改设计文档的冻结结论 | 如字段语义、表结构、API 契约、错误码集合 |
| 增加 MVP 范围 | 例如把 AI/OCR/家庭共享塞进 MVP |
| 阶段验收不通过且无法在范围内修复 | 需要变更范围或退阶段 |
| 发现文档冲突且无法按"文档优先"解决 | 记录到 `docs/OPEN_QUESTIONS.md` |
| 涉及数据结构破坏性变更 | 删除列、修改金额类型、修改同步协议 |

确认结果必须记录在 `management/DECISION_LOG.md`，并更新 `docs/OPEN_QUESTIONS.md` 的状态。

## 13. 禁止事项（总表）

1. 不得跳过需求分析与架构设计直接开发。
2. 不得虚构已完成的开发任务、测试结果或覆盖率。
3. 不得将未确认的方案写成"已冻结"。
4. 不得越阶段开发。
5. 不得修改其他阶段的提示词来"适配"自己的实现。
6. 不得删除既有文档中的历史结论（只能追加与修订并留痕）。
7. 不得提交密钥、令牌、个人数据。
8. 不得为通过测试而放宽断言或跳过用例。
9. 不得在未读取文档的情况下改动与文档相关的代码。
10. 不得自动进入下一阶段（必须由人工发起）。

## 14. 违反处理

发现违反上述规则时，Agent 必须：立即停止当前改动 → 在交接单中记录违反项 → 把阶段状态置为 `REJECTED` 或 `BLOCKED` → 等待人工裁定。