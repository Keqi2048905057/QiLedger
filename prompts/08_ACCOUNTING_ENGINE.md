# PHASE-08 账务引擎

| 字段 | 内容 |
| --- | --- |
| 阶段编号 | PHASE-08 |
| 阶段名称 | 账务引擎（纯 Dart 领域层 + 独立测试 + 共享夹具） |
| 阶段类型 | 代码 |
| 前置依赖 | PHASE-01、PHASE-03、PHASE-05 COMPLETED |
| 当前状态 | NOT_STARTED |

---

## 0. 开卷确认（AGENTS.md §0 强制）

| # | 动作 | 完成 |
| --- | --- | --- |
| 1 | 完整阅读 `AGENTS.md` | [ ] |
| 2 | 阅读 `management/PHASE_STATUS.md`（确认 01、03、05 为 COMPLETED） | [ ] |
| 3 | 阅读 `management/PHASE_DEPENDENCIES.md` | [ ] |
| 4 | 阅读本提示词 §3 全部"必读文档" | [ ] |
| 5 | 阅读 `docs/ARCHITECTURE.md` §6 依赖矩阵 | [ ] |
| 6 | 填写 `management/HANDOFF_TEMPLATE.md` 第 0 节 | [ ] |

## 1. 阶段目标

1. 在 `client/packages/ledger_domain` 中实现**完整、纯函数、可独立测试**的账务计算引擎。
2. 覆盖：余额、收入、支出、转账（含手续费）、退款、**信用卡还款**、软删除、本地日期锚点、DST、单币种校验。
3. 通过属性测试证明 INV-01 ~ INV-11 恒成立。
4. **本阶段不接触数据库、不接触 UI**；必须产出共享夹具供 PHASE-14 的 Python 实现对照。

## 2. 前置依赖

- PHASE-01 `COMPLETED`（需求冻结，含 FR-13 还款）。
- PHASE-03 `COMPLETED`（字段名与类型冻结）。
- PHASE-05 `COMPLETED`（UI 需要的数据视图决定引擎输出结构）。

## 3. 必读文档

| 文档 | 关注章节 |
| --- | --- |
| `AGENTS.md` | §0、§7 账务计算规范、§10 测试规范 |
| `management/PHASE_STATUS.md` / `management/PHASE_DEPENDENCIES.md` / `management/DECISION_LOG.md` | 全文（D-04 双端实现、D-05 本地日期锚点、D-09 时区库） |
| `docs/ACCOUNTING_RULES.md` | 全文（唯一权威；§0 不变量、§2 符号、§9 时间、§12 共享夹具） |
| `docs/DATABASE.md` | §3.4–§3.8（实体字段）、§4.3 时间锚点 |
| `docs/PRD.md` | FR-03/04/05/07/08/09/**13** |
| `docs/TEST_PLAN.md` | §3.1 账务引擎、§12 命令 |

## 4. 详细执行任务

| 序号 | 任务 | 要点 |
| --- | --- | --- |
| T-08-1 | 定义值对象：`Money`（int minor + scale）、`CurrencyCode`、`LocalDate` | 禁止 double |
| T-08-2 | 定义实体：`Account`、`Category`、`Transaction`、`Transfer`、`Budget`（不可变 + `copyWith`） | 与 DATABASE 字段一一对应 |
| T-08-3 | 定义枚举：`AccountKind`、`TransactionKind`、`BudgetPeriod` | 值与 DB `CHECK` 一致 |
| T-08-4 | 实现 `Effects` 计算：交易/转账 → `List<Effect>` | INV-03、D-AC-03（手续费不重复扣） |
| T-08-5 | 实现 `LedgerCalculator.balance(accountId, asOfLocalDate)` | INV-01，基于 `occurred_local_date` |
| T-08-6 | 实现 `netWorth(asOfLocalDate)` | **INV-08 修正版**（带符号直接求和 + `include_in_net_worth`） |
| T-08-7 | 实现 `owedMinor` / `availableCreditMinor` / `overpaidMinor`（**仅展示派生**） | ACCOUNTING_RULES §0 派生表 |
| T-08-8 | 实现统计：月度收入/支出/结余、分类聚合、账户维度、趋势序列 | §7 口径（退款计入自身月份） |
| T-08-9 | 实现预算进度 `budgetUsage(budget, period)` | 含分类子树 |
| T-08-10 | 实现还款派生：`repaymentSuggestion(account)`（返回 `owedMinor` 与可选部分金额校验） | FR-13 |
| T-08-11 | 实现校验器 `LedgerValidator`：`R-RF-*`、`R-TR-*`、金额范围、币种、时间锚点 | 返回结构化错误 |
| T-08-12 | 实现 `MoneyFormatter` / `MoneyParser` | 截断而非四舍五入 |
| T-08-13 | 实现 `PeriodResolver`（月/周边界、DST gap/fold） | **必须用 `timezone` 包**（D-09），禁止自写偏移 |
| T-08-14 | 实现 `refunded_minor` 重算函数（从退款集合派生） | INV-09 |
| T-08-15 | **产出共享夹具**：`tests/fixtures/accounting/*.json`（覆盖全部规则与边界，≥ 20 个文件） | D-04 |
| T-08-16 | 实现 `shared_fixture_test.dart`：读取全部夹具并断言 | 供 PHASE-14 对照 |
| T-08-17 | 编写单元测试：每条 `R-*` 1 正 1 反 | 全覆蓋 |
| T-08-18 | 编写属性测试：1000 组随机账本验证 INV-01~INV-11 | 固定随机种子 |
| T-08-19 | 编写边界测试：1 分、10^13 分、0、负数、多次退款等额、`fee_minor=0` | TEST_PLAN §3.1 |
| T-08-20 | 编写时区测试：UTC+8、UTC-5、DST gap/fold | 与 `tests/fixtures/dst_cases.json` 对齐 |
| T-08-21 | 输出覆盖率报告 | domain ≥ 90%，账务分支 ≥ 95% |
| T-08-22 | 更新台账 | `management/*` |

## 5. 允许修改范围

- `client/packages/ledger_domain/**`（lib 与 test）。
- `client/packages/ledger_domain/pubspec.yaml`（仅增加已审批依赖 `test`、`collection`、`timezone`、`uuid`）。
- `tests/fixtures/accounting/**`、`tests/fixtures/dst_cases.json`。
- `management/*`、`writeups/phase-08/`。

## 6. 禁止修改范围

- 不得引入 Flutter、Drift、Dio、Riverpod 到 domain 包。
- 不得实现持久化、序列化到数据库、网络。
- 不得在 UI 项目写业务计算（PHASE-10/11/12 只能调用 domain）。
- 不得修改 ACCOUNTING_RULES（如发现规则缺陷，登记并请求修订）。
- 不得自写 UTC 偏移算法替代 IANA 库。

## 7. 技术约束

1. 所有金额 `int`（最小单位）；禁止 `double` 参与金额运算。
2. 所有计算为纯函数，无全局状态、无 IO、无隐式时间（时间必须显式传入）。
3. 实体不可变；计算返回新对象。
4. 错误使用密封类型（`sealed class LedgerError`）。
5. 余额一律派生，不存储。
6. 性能：1 万条交易的内存聚合 ≤ 50ms。
7. 所有日期分组用 `LocalDate`（`YYYY-MM-DD`），不用 `DateTime` 换算。

## 8. 预期交付文件

```
client/packages/ledger_domain/lib/
  ledger_domain.dart
  src/money/{money,money_formatter,money_parser}.dart
  src/models/{account,category,transaction,transfer,budget,enums,local_date}.dart
  src/engine/{effects,ledger_calculator,net_worth,statistics,budget_calculator,credit_card}.dart
  src/validation/{ledger_validator,errors}.dart
  src/time/period_resolver.dart
  src/sync/{refunded_recalculator}.dart
client/packages/ledger_domain/test/
  money_test.dart  effects_test.dart  balance_test.dart  net_worth_test.dart
  statistics_test.dart  refund_test.dart  transfer_test.dart  credit_card_test.dart
  repayment_test.dart  budget_test.dart  validator_test.dart  currency_test.dart
  property_invariants_test.dart  timezone_test.dart  shared_fixture_test.dart
tests/fixtures/accounting/*.json          # ≥ 20 个共享夹具（Dart 与 Python 共用）
tests/fixtures/dst_cases.json
```

## 9. 验收标准

1. `dart test` 全绿，用例数 ≥ 100。
2. 覆盖率：行 ≥ 90%，账务引擎分支 ≥ 95%（附报告）。
3. INV-01~INV-11 各有至少 1 个属性测试通过（每组 1000 次随机）。
4. **INV-08 修正点专项用例**：负债账户正余额会计入净资产；`include_in_net_worth=false` 被排除。
5. 退款累加恰好等于原额；超出 1 分被拒；退款计入自身月份。
6. 转账净资产不变；`fee_minor=0` 不生成手续费交易；`fee_minor>0` 生成且金额一致。
7. 信用卡：刷卡/还款（全额/部分/超额）/额度耗尽数值正确。
8. 时区：UTC+8 与 UTC-5 月边界正确；DST gap/fold 与夹具一致；修改时区不改变历史 `occurred_local_date`。
9. 金额解析：`"0.015"` 截断为 1 分；`"abc"`、`""`、`"1e5"` 拒绝。
10. 非 CNY 币种被校验拒绝。
11. domain 包无 Flutter 依赖（`pubspec.yaml` 证据）。
12. 共享夹具 ≥ 20 个，全部通过。

## 10. 测试要求

```bash
cd client/packages/ledger_domain
dart pub get
dart analyze
dart test
dart test --coverage=coverage && dart run coverage:format_coverage --lcov --in=coverage --out=coverage/lcov.info
dart test test/shared_fixture_test.dart
```

附：通过/失败数量、覆盖率数值、失败用例说明。

## 11. 人工确认事项

1. 金额上限（10^13 分）。
2. 信用卡"超额还款"允许并提示（FR-13-6）。
3. 退款计入自身月份（ACCOUNTING_RULES §7.3）是否确认。
4. 共享夹具的目录与格式是否作为双端唯一数据源。

## 12. 失败处理要求

- 若属性测试暴露规则矛盾：以 ACCOUNTING_RULES 为准修正实现；规则本身矛盾则登记 OPEN_QUESTIONS 请求裁定，**不得自行改规则**。
- 若性能不达标：先分析算法（避免 O(n²)），不得用缓存掩盖复杂度。
- 若 `timezone` 包未获审批：**本阶段阻塞**，不得退化为自写偏移算法。

## 13. 阶段完成条件

1. §9 全部满足。
2. 覆盖率报告已附。
3. 共享夹具已提交并全部通过。
4. 人工确认关键算法决策。
5. PHASE_STATUS 更新，测试输出入交接单。

## 14. 下一阶段交接要求

- 交接单需提供：公共 API 清单（类与方法签名）、错误类型清单、测试统计、**共享夹具清单**（供 PHASE-14 Python 实现对照）。
- PHASE-09/10/11/12 只能通过 domain 包的公开 API 进行账务计算。
