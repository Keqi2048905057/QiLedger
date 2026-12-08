# AGENTS.md —— Ledger 项目长期执行规则

> 本文件对本项目内**所有** AI Agent（Codex、Claude、DSH 等）具有强制约束力。
> 任何 Agent 在修改代码或文档之前，必须完整阅读本文件，并阅读当前阶段提示词中列出的"必读文档"。
> 本文件的修改必须由项目发起人确认。

---

## 0. 每个阶段的强制开场动作（不可省略）

任何 Agent 在开始一个阶段之前，必须**按顺序**完成以下 6 步，并在交接单第 0 节逐项勾选：

| # | 动作 | 不做的后果 |
| --- | --- | --- |
| 1 | 完整阅读 `AGENTS.md`（本文件） | 视为违规 |
| 2 | 阅读 `management/PHASE_STATUS.md`，确认当前阶段与前置阶段状态 | 可能越阶段开发 |
| 3 | 阅读 `management/PHASE_DEPENDENCIES.md`，确认依赖矩阵 | 同上 |
| 4 | 阅读当前阶段 `prompts/XX_*.md` **全部"必读文档"**（不是只看提示词本身） | 产出与冻结契约冲突 |
| 5 | 阅读 `docs/ARCHITECTURE.md` §6 依赖矩阵（涉及代码时必读） | 越界依赖 |
| 6 | 填写 `management/HANDOFF_TEMPLATE.md` 的"第 0 节 开卷确认" | 交接无效 |

**结束时**必须：更新 `PHASE_STATUS.md`、追加 `CHANGELOG.md` 条目、填完 `HANDOFF_TEMPLATE.md` 全文，并**实际运行**该阶段要求的测试命令（输出摘要入单）。

## 1. 项目介绍

| 项 | 内容 |
| --- | --- |
| 名称 | Ledger |
| 定位 | Android + Windows 跨平台个人财务记账软件 |
| 核心特性 | 离线优先、匿名可记、云端同步、双端双向一致 |
| 客户端 | Flutter / Dart / Riverpod / GoRouter / SQLite+Drift / Dio / fl_chart / timezone |
| 服务端 | Python / FastAPI / SQLAlchemy / Alembic / PostgreSQL 16 / Docker |
| 阶段总数 | **19 个**（PHASE-00 ~ PHASE-18），提示词 19 份 |
| 文档入口 | `README.md` → `docs/PROJECT_PLAN.md` → 当前阶段 `prompts/XX_*.md` |

**工作目录**：仓库根目录（包含本文件的目录）。所有路径都以仓库根为基准。

## 2. 技术栈约束

### 2.1 已确认技术栈（不得擅自更换）

Flutter、Dart 3、Riverpod（+ `riverpod_generator`）、GoRouter、SQLite + Drift（+ `drift_dev`/`build_runner`/`package:sqlite3`）、Dio、fl_chart、`timezone`、`flutter_timezone`、Python、FastAPI、SQLAlchemy、Alembic、PostgreSQL 16、Docker、Docker Compose、Nginx、Pytest、`dart test`/`flutter test`、Apifox、Git。

### 2.2 待审批技术栈（必须走 ADR / 依赖审批）

- 数据库加密方案（SQLCipher，P1，D-06）
- 认证令牌算法细节（HS256 / EdDSA）
- Windows 分发形态扩展（MSIX，D-08）
- 依赖审批表（`docs/PROJECT_PLAN.md` §9.1）中标注"待审批"的每一项

### 2.3 禁止事项（技术）

1. 不得为"技术新颖性"引入新依赖；新增依赖必须回答"它解决了哪个已证实的、当前无法用现有栈解决的问题？"并登记审批。
2. 禁止引入：GraphQL、gRPC、Kafka/MQ、Kubernetes、微服务拆分、CRDT 库、NoSQL 主存储、WebSocket 实时同步（MVP）。
3. 禁止用 `double`/`float`/`Decimal` 参与账务计算。
4. 禁止手机与 PC 共享同一个数据库文件。
5. 禁止客户端直接访问云数据库。
6. 禁止自写 UTC 偏移算法替代 IANA 时区库（D-09）。
7. 禁止在 MVP 中允许用户配置任意 API 地址（E-05）。

## 3. 代码架构原则

| ID | 原则 | 细则 |
| --- | --- | --- |
| A-01 | 分层依赖单向 | presentation → application → domain；data 实现 domain 接口；domain 不依赖外部库 |
| A-02 | 账务规则唯一**来源** | 规则只写在 `docs/ACCOUNTING_RULES.md`；**实现为 Dart + Python 两套**，以共享夹具保证一致（D-04）。UI 层禁止复制任何计算 |
| A-03 | 离线优先 | 读取先读本地；写入先落本地事务 |
| A-04 | 事务边界明确 | 业务写入 + Outbox 入队必须同一事务 |
| A-05 | 依赖注入 | Riverpod 提供依赖；禁止 widget 内 `new` 数据库或 HTTP 客户端 |
| A-06 | 不可变模型 | 领域实体不可变，变更返回新实例 |
| A-07 | 显式错误 | Result/Either 或自定义异常；禁止吞异常 |
| A-08 | 平台差异集中 | `Platform.isAndroid` 只允许出现在 `lib/platform/` 与 `layout/` |
| A-09 | 小步提交 | 每个任务一个可验证改动 |
| **A-10** | **派生值不可作依据** | `refunded_minor`、余额、统计、`owed`、`available_credit` 等派生值**禁止**作为冲突合并依据或写入真值 |
| **A-11** | **版本双轨** | 本地编辑只增 `local_revision`；`version`/`sync_base_version` 只由服务端写入结果更新 |

模块依赖矩阵见 `docs/ARCHITECTURE.md` §6，违反即为缺陷。

## 4. 命名规范

| 类别 | 规范 | 示例 |
| --- | --- | --- |
| Dart 文件 | snake_case | `transaction_form.dart` |
| Dart 类 | UpperCamelCase | `TransactionRepository` |
| Dart 变量/方法 | lowerCamelCase | `amountMinor`、`calculateBalance` |
| Dart 常量/枚举值 | lowerCamelCase | `defaultCurrency`、`AccountKind.creditCard` |
| Python 模块 | snake_case | `sync_service.py` |
| Python 类 | UpperCamelCase | `SyncService` |
| Python 函数 | snake_case | `apply_push_batch` |
| 数据库表 | 复数 snake_case | `transactions` |
| 数据库字段 | snake_case，金额 `*_minor` | `amount_minor`、`fee_minor` |
| 布尔字段 | `is_` / `has_` 前缀 | `is_archived` |
| 时间字段 | 绝对 `*_at`；本地日期 `*_local_date`；时区 `*_tz` | `occurred_at`、`occurred_local_date` |
| API 路径 | 复数 + snake_case 字段 | `/transactions`、`/sync/push` |
| JSON 字段 | snake_case | `client_op_id` |
| 环境变量 | 大写 snake | `JWT_SECRET` |
| 测试文件 | Dart `*_test.dart` / Python `test_*.py` | `accounting_engine_test.dart` |
| 分支名 | `phase-<NN>/<short-desc>` | `phase-08/accounting-engine` |

**禁止**：拼音命名；非公认缩写（`id`/`url`/`db`/`api` 除外）；同一概念多种英文名（`bill` 与 `transaction` 混用、`fee_amount_minor` 与 `fee_minor` 混用）。

## 5. 文件和模块职责

```
AGENTS.md               项目长期执行规则（本文件）
README.md               入口说明、当前阶段、快速开始
docs/                   设计文档（权威来源）
docs/decisions/         ADR
prompts/                阶段提示词（19 份，00~18）
management/             项目台账
client/                 Flutter monorepo
  pubspec.yaml          workspace 根
  apps/ledger_app/      唯一可运行应用（含 test/ 与 integration_test/）
  packages/ledger_domain|ledger_data|ledger_ui  各含 lib/ 与 test/
backend/                FastAPI 应用
  app/  alembic/  tests/
deploy/                 Docker / Nginx / 脚本 / env 模板
scripts/                一致性检查与依赖边界检查脚本
tests/                  跨端契约 / E2E / 共享夹具
writeups/               过程记录（非交付物）
```

**规则**

1. 新文件必须落在职责对应的目录；不得在仓库根新建散落代码文件。
2. Dart 测试与被测包同目录（`<package>/test/`）；Python 测试在 `backend/tests/`、`tests/contract/`、`tests/e2e/`。
3. `writeups/` 内容不作为验收依据。
4. **服务端迁移目录唯一**：`backend/alembic/versions/`，禁止新建 `backend/migrations/`。

## 6. 数据库开发规范

1. 先改 `docs/DATABASE.md` 与 `docs/ER_DIAGRAM.md`，再改代码。
2. 服务端变更通过 Alembic revision；禁止直接改库。
3. 客户端 Drift 变更必须提升 `schemaVersion` 并写 `onUpgrade`。
4. 唯一约束必须配合软删除（部分唯一索引或生成列 + 复合唯一）。
5. 禁止物理删除业务数据（保留期清理任务除外）。
6. 查询参数化；禁止字符串拼接 SQL。
7. 列表查询必须有索引支撑，并在文档记录使用的索引。
8. 金额一律 `BIGINT`/`INTEGER`（最小单位）；时间 UTC；另存本地日期锚点。
9. 迁移必须可重复执行于空库与老库，并提供 `downgrade`。
10. Windows 数据目录为 `%LOCALAPPDATA%\Ledger\data\`；WAL 备份必须用 `VACUUM INTO`。

## 7. 账务计算规范

1. 唯一权威：`docs/ACCOUNTING_RULES.md`。
2. 余额是派生值：不得写入"结算后余额"作为真值。
3. 金额一律整数最小单位；禁止浮点。
4. 退款必须关联原交易，累计不超过原额；退款计入**自身**日期所属月份。
5. 转账不改变净资产；手续费独立计为支出，且 `fee_minor` 必须与手续费交易金额一致。
6. 信用卡为负债账户，余额为负表示欠款；**禁止从信用卡转出**；还款以转账实现，支持部分与超额。
7. 净资产按 INV-08：对计入净资产的未删除账户**带符号直接求和**，不得再用 `max(0,-balance)` 二次扣减。
8. 软删除记录不参与任何计算。
9. 任何新账务规则必须先在 ACCOUNTING_RULES 落文档，再写共享夹具，再写测试，再写实现（测试先行）。
10. Dart 与 Python 实现必须读同一批 `tests/fixtures/accounting/*.json`。

## 8. 同步规范

1. 增量游标**唯一**为服务端 `change_log.seq`。
2. 本地编辑只增 `local_revision`，不修改 `version`/`sync_base_version`。
3. Outbox 折叠必须满足 SYNC_PROTOCOL §3.4 全部条件；"删除→恢复"不得被折叠。
4. 财务字段（F 级）冲突**禁止**自动合并，必须人工确认（D-02）。
5. 冲突记录以服务端 `sync_conflicts` 为权威，客户端 `conflicts` 为只读镜像。
6. 推送必须幂等，`client_op_id` 全局唯一。
7. 禁止物理删除传播；删除即软删除。
8. 禁止"跳过自身回放"优化（SYNC PL-06）。
9. 设备被撤销时，本地待同步数据**不得**丢弃。

## 9. 安全规范

1. 所有业务接口强制用户域隔离，`user_id` 只来自令牌。
2. 跨用户访问统一返回 404。
3. 密码使用 Argon2id；禁止明文/可逆存储。
4. Refresh Token 旋转、可撤销、落库存哈希；**并发刷新必须单飞**。
5. 密钥只经环境变量注入，禁止硬编码、禁止入库。
6. 日志不得记录金额、备注原文、令牌、密码。
7. 客户端令牌只存平台安全存储。
8. 备份文件必须带摘要校验；MVP 不加密但必须提示风险。
9. 新增任何"外部输入"处理都必须在 PR 描述中列出校验点。
10. 不得在文档中声称"已完成加密"而未在目标平台验证。

## 10. 测试规范

1. 测试先行：账务规则、同步协议、API 契约三类必须先有测试。
2. 每个阶段交付必须**实际运行**阶段提示词列出的测试命令，并附输出摘要。
3. 不允许跳过测试通过验收；环境缺失必须记录并标记 `BLOCKED`。
4. 覆盖率门槛见 `docs/TEST_PLAN.md` §2。
5. 禁止为迁就错误实现而改测试；须在交接单记录判断依据。
6. 每个修复的缺陷补一条回归测试。
7. **禁止交叉执行**：Dart 测试不给 `pytest`，Python 测试不给 `flutter test`。
8. 测试命令以 `docs/TEST_PLAN.md` §12 为准，路径必须真实存在。

## 11. 文档更新规范

| 变更类型 | 必须更新的文档 |
| --- | --- |
| 数据表/字段 | `docs/DATABASE.md`、`docs/ER_DIAGRAM.md` |
| API 端点/字段/错误码 | `docs/API_SPEC.md` |
| 同步行为 | `docs/SYNC_PROTOCOL.md` |
| 账务规则 | `docs/ACCOUNTING_RULES.md` + `tests/fixtures/accounting/` |
| UI 结构/组件/令牌/页面清单 | `docs/UI_UX_SPEC.md`、`docs/UI_COMPONENTS.md` |
| 架构/依赖方向 | `docs/ARCHITECTURE.md`，必要时新增 ADR |
| 安全策略 | `docs/SECURITY.md` |
| 测试策略 | `docs/TEST_PLAN.md` |
| 阶段进度 | `management/PHASE_STATUS.md` |
| 每次交付 | `management/CHANGELOG.md` + `management/HANDOFF_TEMPLATE.md` |
| 重要技术决策 | `docs/decisions/ADR-XXX-*.md` + `management/DECISION_LOG.md` + `docs/OPEN_QUESTIONS.md` 状态 |
| MVP/P1 边界 | `docs/PRD.md` §6 **与** `docs/PROJECT_PLAN.md` §8（必须同步） |

**规则**：文档与代码不一致时，**以文档为准**：改代码，或先改文档并说明理由。

## 12. 阶段执行规范

1. 每轮只执行**一个**阶段，且必须使用 `prompts/` 中对应提示词。
2. 开始前：执行 §0 的 6 个动作。
3. 开始前：确认前置阶段在 `PHASE_STATUS.md` 中为 `COMPLETED`。
4. 执行中：不越界（不实现后续阶段功能，不顺带重构无关模块）。
5. 结束时：更新 `PHASE_STATUS.md`、`CHANGELOG.md`、`HANDOFF_TEMPLATE.md`。
6. 状态只能按 §13 的状态机流转。
7. **未运行测试不得标记完成**；不得把"移到后续阶段"写成"已修复"。

## 13. 人工确认机制与状态机

### 13.1 必须停下等待人工确认（标记 `REVIEW_REQUIRED`）

| 触发 | 说明 |
| --- | --- |
| 引入新依赖 | 任何 `pubspec.yaml` / `pyproject.toml` 新增依赖 |
| 更改技术栈 | §2 之外的技术选择 |
| 修改冻结结论 | 字段语义、表结构、API 契约、错误码集合 |
| 增加 MVP 范围 | AI/OCR/家庭共享/多币种等 |
| 阶段验收不通过且无法在范围内修复 | |
| 发现文档冲突且无法按"文档优先"解决 | 记录到 `OPEN_QUESTIONS.md` |
| 破坏性数据结构变更 | 删除列、修改金额类型、修改同步协议 |

确认结果必须记入 `management/DECISION_LOG.md`，并更新 `OPEN_QUESTIONS.md` 状态。

### 13.2 阶段状态机

```
NOT_STARTED → IN_PROGRESS → (REVIEW_REQUIRED | BLOCKED | REJECTED)
REVIEW_REQUIRED → COMPLETED（仅人工）| REJECTED | IN_PROGRESS
BLOCKED → IN_PROGRESS（障碍解除后）
REJECTED → IN_PROGRESS（整改后）
COMPLETED 为终态；回退必须由人工发起并记录
```

Agent 只能写 `IN_PROGRESS` / `BLOCKED` / `REVIEW_REQUIRED`；`COMPLETED` / `REJECTED` 只能由人工写入。

## 14. 禁止事项（总表）

1. 不得跳过需求分析与架构设计直接开发。
2. 不得虚构已完成的开发任务、测试结果或覆盖率。
3. 不得将未确认方案写成"已冻结"。
4. 不得越阶段开发。
5. 不得修改其他阶段的提示词来"适配"自己的实现。
6. 不得删除既有文档中的历史结论（只能追加与修订并留痕）。
7. 不得提交密钥、令牌、个人数据。
8. 不得为通过测试而放宽断言或跳过用例。
9. 不得在未读取文档的情况下改与文档相关的代码。
10. 不得自动进入下一阶段（必须由人工发起）。
11. 不得把"移到后续阶段"标记为"已修复"。
12. 不得用模拟输出冒充真实验证。

## 15. 违反处理

发现违反时，Agent 必须：立即停止当前改动 → 在交接单中记录违反项 → 把阶段状态置为 `REJECTED` 或 `BLOCKED` → 等待人工裁定。