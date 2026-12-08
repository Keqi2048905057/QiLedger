# Ledger 账务计算规则（ACCOUNTING_RULES）

| 项目 | 内容 |
| --- | --- |
| 版本 | v1.0（待 PHASE-08 评审冻结） |
| 权威性 | 本文档是账务计算的**唯一权威**。客户端账务引擎、服务端校验、测试用例必须以本文档为准 |
| 关联 | DATABASE、PRD FR-03/04/05、TEST_PLAN |

---

## 0. 全局不变量（Invariants）

任何时刻（任一账户、任一时间点）都必须成立以下等式。PHASE-08 必须以属性测试（property test）逐条断言。

| ID | 不变量 |
| --- | --- |
| INV-01 | `balance(a, t) = opening_balance(a) + Σ effects(a, ≤t)` |
| INV-02 | 对任一交易 `x`：`refunded(x) ≤ amount(x)` |
| INV-03 | 转账不改变净资产：`Σ effects = 0`（转账本体，不含手续费） |
| INV-04 | 所有金额 `amount_minor ∈ ℤ`，且业务金额 > 0（退款、调整除外，见 §4） |
| INV-05 | 已软删除的记录不参与任何余额或统计计算 |
| INV-06 | 同一 `client_op_id` 在任何一端重复应用，结果幂等 |
| INV-07 | 金额加总与顺序无关（整数加法 + 无浮点） |
| INV-08 | `net_worth = Σ(asset balances) − Σ(liability owed)`，负债 `owed = max(0, -balance)` |

## 1. 金额表示

| 规则 | 值 |
| --- | --- |
| 存储类型 | `BIGINT`（PG）/ `INTEGER`（SQLite，SQLite INTEGER 为 64 位），单位：最小货币单位（CNY 为分） |
| Dart 类型 | `int`（64 位） |
| Python 类型 | `int`（Python 原生大整数，DB 层映射 BigInteger） |
| 显示 | `formatMoney(int minor, {String symbol = '¥', int scale = 2})` |
| 解析 | 字符串 → 整数分：按小数点拆分，最多 `scale` 位小数，多余位**截断而非四舍五入**，并在 UI 明确提示 |
| 禁止 | `double`、`float`、`Decimal` 参与账务加减（服务端如需要高精度导出才允许 Decimal 仅做字符串格式化） |

**金额边界**：单笔金额上限 922,337,203,685,477（≈ 9.22e15 分 = 92 万亿）× 安全系数 100，实际业务限制 `10^13` 分（1000 亿元），超过直接拒绝并返回 `AMOUNT_OUT_OF_RANGE`。

## 2. 账户类型与符号语义

| 类型 `kind` | 语义 | 余额符号 | 计入净资产 |
| --- | --- | --- | --- |
| `cash` | 现金 | 正 = 持有 | 资产 |
| `debit_card` 储蓄卡 | 银行存款 | 正 = 持有 | 资产 |
| `e_wallet` 电子钱包 | 支付宝/微信等 | 正 = 持有 | 资产 |
| `investment` 投资 | 证券/基金 | 正 = 持有 | 资产 |
| `credit_card` 信用卡 | 额度型负债 | **负 = 欠款** | 负债（`owed = max(0, -balance)`） |
| `loan` 负债 | 借款 | 负 = 欠款 | 负债 |

**信用卡语义**：

- 初始 `opening_balance = 0`。刷卡支出 `expense` 使余额 −= amount（负债增加）。
- 还款 = 从 `debit_card` 转账到信用卡：转出方 −、信用卡 +，信用卡余额向 0 回升。
- 可用额度 `available = credit_limit + balance`（balance ≤ 0 时正确），余额为正（多还了）时 `available = credit_limit + balance` 仍成立但需在 UI 提示"账户超额还款"。
- 应还金额 `owed = max(0, -balance)`。
- **信用卡支出不得因余额不足而拦截**，只提示"本次刷卡后额度将超出"。

## 3. 交易类型与资金流向（Effects）

一笔交易对账户的影响统一抽象为 `Effect { account_id, delta_minor }`。

| 交易 `kind` | 执行主体 | `primary_account` | 其他 | 效果 |
| --- | --- | --- | --- | --- |
| `expense` 支出 | 记账 | 支出账户 | `category_id` | `delta = -amount`（信用卡：`-amount` 即负债增加，语义一致） |
| `income` 收入 | 记账 | 入账账户 | `category_id` | `delta = +amount` |
| `refund` 退款 | 从原支出发起 | 入账账户 | `related_transaction_id` | `delta = +amount`；原交易 `refunded_minor += amount` |
| `transfer` 转账 | 记账 | `from_account_id` | `to_account_id` | `from: -amount`，`to: +amount`（净值 0） |
| `transfer_fee`（手续费） | 随转账生成，独立 `expense` 交易 | `from_account_id` | `category_id = 手续费分类` | `delta = -fee`，计入支出统计 |

> **设计决策 D-AC-01**：转账与手续费拆成两条记录，理由是手续费属于"支出"，需要在统计中体现；若并入转账会破坏 INV-03 的清晰性。`transfers.fee_amount_minor` 冗余保存并在 `transactions` 中另存一条 `kind=expense` 并带 `source_transfer_id` 外键，二者必须一致。

## 4. 退款规则

| ID | 规则 |
| --- | --- |
| R-RF-01 | 只能对 `kind=expense` 且未删除的交易发起退款 |
| R-RF-02 | `sum(active refunds of x).amount ≤ x.amount`，超出即拒绝 `REFUND_EXCEEDS_ORIGINAL` |
| R-RF-03 | 退款可多次、可部分；退款金额 > 0 |
| R-RF-04 | 退款入账账户默认 = 原交易账户，可改为其他账户（同币种） |
| R-RF-05 | 退款不改写原交易的账户与分类；原交易 `refunded_minor` 为派生缓存，可由退款记录重算 |
| R-RF-06 | 原交易存在退款（未删除）时，删除原交易需先删除退款，否则返回 `TRANSACTION_HAS_REFUNDS` |
| R-RF-07 | 删除退款时，原交易 `refunded_minor` 减少 |
| R-RF-08 | 统计中：分类支出净额 = `Σ expense.amount − Σ refund.amount`（同分类，退款继承原交易分类） |

## 5. 转账规则

| ID | 规则 |
| --- | --- |
| R-TR-01 | `from ≠ to`，否则 `TRANSFER_SAME_ACCOUNT` |
| R-TR-02 | 金额 > 0，手续费 ≥ 0 |
| R-TR-03 | 同币种（MVP），否则 `CURRENCY_MISMATCH` |
| R-TR-04 | 转出余额不足：允许（透支），UI 提示 |
| R-TR-05 | 转账不参与收入/支出统计（自身），但手续费参与 |
| R-TR-06 | 转账与信用卡：从信用卡转账（取现）会产生手续费与利息语义，MVP **禁止**从信用卡转出，返回 `TRANSFER_FROM_CREDIT_CARD_NOT_SUPPORTED` |
| R-TR-07 | 删除转账：同时删除（软）其手续费交易 |
| R-TR-08 | 转账两条效果必须是原子的，不允许只落一侧 |

## 6. 余额计算

```
balance(account, at) =
    opening_balance_minor
  + Σ { t.amount  | t.kind=income,   t.account = account, t.time ≤ at, t.deleted_at = null }
  − Σ { t.amount  | t.kind=expense,  t.account = account, t.time ≤ at, t.deleted_at = null }
  + Σ { t.amount  | t.kind=refund,   t.account = account, t.time ≤ at, t.deleted_at = null }
  − Σ { tr.amount | tr.from = account, tr.time ≤ at, tr.deleted_at = null }
  + Σ { tr.amount | tr.to   = account, tr.time ≤ at, tr.deleted_at = null }
```

**实现要求**：

1. 余额是**派生值**，不在 `accounts` 表存储为真值（Q-09 待确认"是否允许只读缓存列"）。
2. 计算必须基于**发生时间**（`occurred_at`），不是创建时间。
3. 聚合必须一次 SQL 完成（客户端的 Drift 自定义查询，或服务端的 `UNION ALL` 聚合），不得 N+1。
4. 时区：所有时间以 UTC 毫秒存储；统计的"某月"边界由**用户本地时区**换算为 UTC 区间后查询。

## 7. 统计口径

| 指标 | 定义 |
| --- | --- |
| 本月收入 | Σ income（本月，未删除） |
| 本月支出 | Σ expense（本月）+ Σ 转账手续费（本月） − Σ refund（本月，按原交易分类计入） |
| 本月结余 | 收入 − 支出 |
| 分类支出 | 按 `category_id` 归并；二级分类计入其一级父分类 |
| 净资产 | INV-08 |
| 预算已用 | 该预算覆盖范围内（总额/分类子树）的当月支出净额 |

> **统计必须排除 `deleted_at != null` 与 `is_archived` 账户的可选开关**。归档账户：历史交易仍计入统计（默认），UI 提供"隐藏归档账户"开关。

## 8. 分类结算与继承

- 退款继承原交易的 `category_id`（若原分类已删除，仍按存储 id 统计，UI 显示"(已删除) 分类名"快照字段 `category_name_snapshot`）。
- 删除分类不改变历史交易指向；交易保留 `category_id`，展示使用快照名。

## 9. 时间与周期

| 规则 | 说明 |
| --- | --- |
| 存储 | UTC 毫秒（客户端）/ `TIMESTAMPTZ`（服务端） |
| 月份边界 | 以用户设置时区（默认设备时区）计算 `[月初 00:00, 下月初 00:00)` |
| 预算周期 | MVP 为自然月；`period_start` 存储 `date`（当月 1 日） |
| 账单日/还款日 | 信用卡 `statement_day ∈ [1,28]`（避免月末缺日问题）；MVP 不做自动生成还款交易 |

## 10. 编辑与删除的影响

| 操作 | 对余额 | 对统计 | 同步 |
| --- | --- | --- | --- |
| 编辑金额 | 按差额重算（派生，不需增量维护） | 重算 | `version+1`，Outbox upsert |
| 编辑账户 | 原账户与新账户的效果都应消失/出现（重新派生） | 重算 | 同上 |
| 软删除 | 该记录效果消失 | 减少 | `deleted_at` 设定，Outbox upsert（携带 `deleted_at`） |
| 恢复 | 效果恢复 | 恢复 | `deleted_at = null` |

> **重要**：由于余额是完全派生的，编辑/删除不需要"补偿记录"，只需重算。这是选择派生余额的核心收益。

## 11. 计算精度与舍入

| 场景 | 规则 |
| --- | --- |
| 金额解析 | 截断多余小数位（不四舍五入），并提示 |
| 百分比（预算进度） | 使用整数分做除法，展示四舍五入到 0.1% |
| 图表 | 展示层允许 double，但不得回写为金额 |
| 多币种折算（P2） | 汇率固定为 `rate_e8`（×10^8 整数），折算 `amount_minor * rate_e8 / 10^8`，使用整数除法 + `round half up`，结果仍为整数分 |

## 12. 测试要求（供 PHASE-08 / 17 使用）

| 类型 | 要求 |
| --- | --- |
| 单元测试 | 每条 R-* 规则至少 1 个正例 + 1 个反例 |
| 属性测试 | INV-01～INV-08 随机生成 1000 组账本，全部成立 |
| 边界 | 金额 1 分、10^13 分、0、负数；退款 = 原额；多次退款累加恰好等于原额 |
| 时区 | UTC+8 月初边界、UTC-5 月初边界、跨夏令时 |
| 信用卡 | 刷卡/还款/超额还款/额度耗尽 |
| 回归 | 每个修复的 bug 增加一条用例并保留 |