# PHASE-08 账务引擎

| 字段 | 内容 |
| --- | --- |
| 阶段编号 | PHASE-08 |
| 阶段名称 | 账务引擎（纯 Dart 领域层 + 独立测试） |
| 阶段类型 | 代码 |
| 前置依赖 | PHASE-01、PHASE-03、PHASE-05 COMPLETED |

---

## 1. 阶段目标

1. 在 `packages/ledger_domain` 中实现**完整、纯函数、可独立测试**的账务计算引擎。
2. 覆盖：余额、收入、支出、转账（含手续费）、退款、信用卡、软删除、时区月边界、多币种预留。
3. 通过属性测试证明 8 条不变量恒成立。
4. **本阶段不接触数据库、不接触 UI**。

## 2. 前置依赖

- PHASE-01 `COMPLETED`（需求冻结）。
- PHASE-03 `COMPLETED`（字段名与类型冻结）。
- PHASE-05 `COMPLETED`（UI 需要的数据视图决定引擎输出结构）。

## 3. 必读文档

- `docs/ACCOUNTING_RULES.md` 全文（唯一权威）。
- `docs/DATABASE.md` §3.4-§3.8（实体字段）。
- `docs/PRD.md` FR-03/04/05/07/08/09。
- `docs/TEST_PLAN.md` §3.1。

## 4. 详细执行任务

| 序号 | 任务 | 要点 |
| --- | --- | --- |
| T-08-1 | 定义值对象：`Money`（int minor + scale）、`CurrencyCode`、`MoneyRange` | 禁止 double |
| T-08-2 | 定义实体：`Account`、`Category`、`Transaction`、`Transfer`、`Budget`（不可变 + `copyWith`） | 与 DATABASE 字段一一对应 |
| T-08-3 | 定义 `AccountKind`、`TransactionKind`、`BudgetPeriod` 枚举 | 值与 DB 一致 |
| T-08-4 | 实现 `Effects` 计算：把交易/转账转换为 `List<Effect>` | INV-03 |
| T-08-5 | 实现余额计算 `LedgerCalculator.balance(accountId, at)` | INV-01 |
| T-08-6 | 实现净资产 `netWorth(at)` | INV-08 |
| T-08-7 | 实现统计：月度收入/支出/结余、分类聚合、账户维度、趋势序列 | ACCOUNTING_RULES §7 |
| T-08-8 | 实现预算进度 `budgetUsage(budget, period)` | 含分类子树 |
| T-08-9 | 实现校验器 `LedgerValidator`：R-RF-*、R-TR-*、金额范围等 | 返回结构化错误 |
| T-08-10 | 实现金额解析/格式化工具 `MoneyFormatter` | 截断而非四舍五入 |
| T-08-11 | 实现时区月边界工具 `PeriodResolver` | 依赖 `timezone` 包或自实现 UTC+offset（评审决定） |
| T-08-12 | 实现信用卡派生：`owed`、`availableCredit` | ACCOUNTING_RULES §2 |
| T-08-13 | 编写单元测试：每条规则 1 正 1 反 | 全覆蓋 |
| T-08-14 | 编写属性测试：1000 组随机账本验证 INV-01..08 | 使用 `test` + 随机种子固定 |
| T-08-15 | 编写边界测试：1 分、10^13 分、0、负数、多次退款等额 | TEST_PLAN §3.1 |
| T-08-16 | 编写时区测试：UTC+8、UTC-5、夏令时 | |
| T-08-17 | 输出覆盖率报告，domain 行覆盖 ≥ 90%、账务分支 ≥ 95% | |

## 5. 允许修改范围

- `client/packages/ledger_domain/**`（lib 与 test）。
- 必要时 `pubspec.yaml` 增加 `test`、`collection`、`timezone`（需评审）。
- `management/*`、`writeups/phase-08/`。

## 6. 禁止修改范围

- 不得引入 Flutter、Drift、Dio、Riverpod 到 domain 包。
- 不得实现持久化、序列化到数据库、网络。
- 不得在 UI 项目中写业务计算（PHASE-10/11/12 只能调用 domain）。
- 不得修改 ACCOUNTING_RULES（如发现规则缺陷，登记并请求修订）。

## 7. 技术约束

1. 所有金额 `int`（分）；禁止 `double` 参与金额运算。
2. 所有计算为纯函数，无全局状态、无 IO、无时间隐式依赖（时间必须显式传入）。
3. 实体不可变；计算返回新对象。
4. 错误使用密封类型（`sealed class LedgerError`），禁止抛出未分类异常。
5. 余额一律派生，不存储。
6. 性能：1 万条交易的余额聚合在内存中 ≤ 50ms（不含 DB）。

## 8. 预期交付文件

```
client/packages/ledger_domain/lib/
  ledger_domain.dart
  src/money/money.dart
  src/money/money_formatter.dart
  src/money/money_parser.dart
  src/models/{account,category,transaction,transfer,budget}.dart
  src/models/enums.dart
  src/engine/effects.dart
  src/engine/ledger_calculator.dart
  src/engine/statistics.dart
  src/engine/budget_calculator.dart
  src/validation/ledger_validator.dart
  src/validation/errors.dart
  src/time/period_resolver.dart
  src/version/schema_version.dart
client/packages/ledger_domain/test/
  money_test.dart  effects_test.dart  balance_test.dart  statistics_test.dart
  refund_test.dart  transfer_test.dart  credit_card_test.dart  budget_test.dart
  validator_test.dart  property_invariants_test.dart  timezone_test.dart
```

## 9. 验收标准

1. `dart test` 全绿，测试数量 ≥ 80 个用例。
2. 覆盖率：行 ≥ 90%，账务引擎分支 ≥ 95%（附报告）。
3. INV-01..INV-08 各有至少 1 个属性测试通过（每组 1000 次随机）。
4. 退款累加恰好等于原额、超出 1 分被拒。
5. 转账净资产不变（含手续费场景净资产减少恰好等于手续费）。
6. 信用卡：刷卡/还款/超额还款/额度耗尽数值正确。
7. 时区：UTC+8 与 UTC-5 的月边界分别正确。
8. 金额解析：`"0.015"` 截断为 1 分；`"abc"`、`""`、`"1e5"` 拒绝。
9. domain 包无 Flutter 依赖（`pubspec.yaml` 证据）。

## 10. 测试要求

```bash
cd client/packages/ledger_domain
dart pub get
dart analyze
dart test
dart test --coverage=coverage && dart run coverage:format_coverage --lcov --in=coverage --out=coverage/lcov.info
```

附：通过/失败数量、覆盖率数值、失败用例说明。

## 11. 人工确认事项

1. 时区方案（`timezone` 包 vs 自实现 offset）。
2. 金额上限（建议 10^13 分）。
3. 信用卡"超额还款"是否允许（建议允许并提示）。

## 12. 失败处理要求

- 若属性测试暴露规则矛盾：以 ACCOUNTING_RULES 为准修正实现；若规则本身矛盾，登记 OPEN_QUESTIONS 并请求人工裁定，不得自行改规则。
- 若性能不达标：先分析算法（避免 O(n²)），不得用缓存掩盖复杂度过高。

## 13. 阶段完成条件

1. 第 9 节全部满足。
2. 覆盖率报告已附。
3. 人工确认关键算法决策。
4. PHASE_STATUS 更新。

## 14. 下一阶段交接要求

- 交接单需提供：公共 API 清单（类与方法签名）、错误类型清单、测试用例统计。
- PHASE-09/10/11/12 只能通过 domain 包的公开 API 进行账务计算。