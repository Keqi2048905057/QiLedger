# Ledger 账务计算规则（ACCOUNTING_RULES）

| 项目 | 内容 |
| --- | --- |
| 版本 | **v2.1（PHASE-00 最终验收补充）** |
| 权威性 | 本文档是账务计算的**唯一权威**。客户端账务引擎、服务端校验、测试用例必须以本文档为准 |
| 关联 | DATABASE v2.0、PRD FR-03/04/05/13、TEST_PLAN、SYNC_PROTOCOL INV-06 |
| 整改依据 | 审查 B-01（INV-08 公式错误）、B-05（时区锚点）、B-币种（量纲）、B-手续费（一致性）、D-04（双端实现+共享夹具）、D-05 |

> **v2.1（2026-12-08，PHASE-00 最终验收）**：按用户确认，显式化退款口径——退款**不计入收入**、只作原消费分类的负向支出调整；退款**不得改变**原交易日期与金额（新增 R-RF-11 / R-RF-12）。**未修改任何公式或不变量**，INV-08 保持 `Σ counted balance`。

> **v2.0 实质变化**
> 1. **INV-08 净资产公式修正**：原式 `Σ(资产余额) − Σ(负债 owed)` 会把负债账户的"负余额已计入资产 Σ"重复扣减。现改为按"账户符号约定 + 是否计入净资产 + 负债符号"三项显式定义（§0 INV-08）。
> 2. **时间口径改为本地日期锚点**：所有按日/月/周的分组使用 `occurred_local_date`，不做运行时 UTC 换算（§9）。
> 3. **INV-09 新增**：`refunded_minor` 与退款记录必须一致（派生值不得作为合并/统计真值）。
> 4. **INV-10 新增**：`transfers.fee_minor` 与其手续费交易金额必须一致（手续费不重复计入余额）。
> 5. **MVP 单币种强制校验**：`currency='CNY'`、`currency_scale=2`，两端同时校验（§1.3）。

---

## 0. 全局不变量（Invariants）

任何时刻（任一账户、任一时间点）都必须成立以下等式。PHASE-08 必须以属性测试逐条断言；服务端在 PHASE-14 用同一批共享夹具复验（D-04）。

| ID | 不变量 | 说明 |
| --- | --- | --- |
| INV-01 | `balance(a, t) = opening_balance(a) + Σ effects(a, date ≤ t)` | `effects` 见 §3；比较基于 `occurred_local_date` |
| INV-02 | 对任一 `kind='expense'` 的交易 `x`：`refunded(x) ≤ amount(x)` | |
| INV-03 | 转账本体不改变净资产：`Σ effects(transfer) = 0` | 不含手续费 |
| INV-04 | 所有金额 `amount_minor ∈ ℤ` 且 `> 0`（退款、调整除外，见 §4） | |
| INV-05 | 已软删除的记录（`deleted_at IS NOT NULL`）不参与任何余额或统计计算 | |
| INV-06 | 同一 `client_op_id` 在任何一端重复应用，结果幂等 | |
| INV-07 | 金额加总与顺序无关（整数加法 + 无浮点） | |
| **INV-08** | **`net_worth = Σ_{a ∈ counted, a.kind ∉ liability} balance(a) + Σ_{a ∈ counted, a.kind ∈ liability} balance(a)`**，其中 `counted = {a : a.include_in_net_worth = true AND a.deleted_at IS NULL AND a.currency = 'CNY' AND a.currency_scale = 2}`（MVP 币种守卫） | **修正公式**（见下方说明） |
| **INV-09** | 对任一交易 `x`：`x.refunded_minor = Σ_{r: r.kind='refund', r.related_transaction_id = x.id, r.deleted_at IS NULL} r.amount_minor` | 派生缓存一致性 |
| **INV-10** | 对任一转账 `tr`：`tr.fee_minor = 0 ⟺ tr.fee_transaction_id IS NULL`；`fee_minor > 0` 时 `transactions[tr.fee_transaction_id].amount_minor = tr.fee_minor` 且该交易 `kind='expense'`、`account_id = tr.from_account_id`、`source_transfer_id = tr.id` | 手续费一致性 |
| INV-11 | 任一转账 `tr` 的两条资金流向（from/to）必须同生同灭 | 原子性 |

### INV-08 为何要修正（原公式错误分析）

**原 v1.0 公式**：`net_worth = Σ(asset balances) − Σ(liability owed)`，其中 `owed = max(0, -balance)`。

**错误**：`Σ(asset balances)` 只统计资产类账户，`Σ(liability owed)` 又把负债账户的欠款再扣一次。表面上看起来"对"，但在以下场景会算错：

| 场景 | 真实净资产 | 原公式结果 | 差异 |
| --- | --- | --- | --- |
| 现金 5000，信用卡欠 3000 | 2000 | 5000 − 3000 = 2000 | 正确 |
| 现金 5000，贷款账户余额 +2000（多还款，形成债权） | 7000 | 5000 − max(0,−2000)=5000−0 = 5000 | **少算 2000** |
| 现金 5000，信用卡超额还款后余额 +500（可用额度变大） | 5500 | 5000 − 0 = 5000 | **少算 500** |
| 现金 5000，`include_in_net_worth=false` 的储蓄卡 10000 | 5000 | 15000 − 0 = 15000 | **多算 10000**（原式未考虑开关） |

**根因**：负债账户的余额**本身就是带符号的净资产贡献**（负数 = 减少净资产，正数 = 增加净资产）。用 `max(0, -balance)` 会把"正余额（多还/债权）"截断成 0，并且原式也没有应用 `include_in_net_worth`。

**正确公式**：

```
net_worth = Σ_{a ∈ counted} balance(a)

counted = { a | a.deleted_at IS NULL AND a.include_in_net_worth = true
              AND a.currency = 'CNY' AND a.currency_scale = 2 }   -- MVP 币种守卫

且 balance(a) 已按 §2 的符号约定计算：
  - 资产类（cash / debit_card / e_wallet / investment）：balance 为正表示持有
  - 负债类（credit_card / loan）：balance 为负表示欠款
```

**币种守卫（MVP，用户最终验收确认）**：净资产求和只允许 `CNY/2` 账户进入。若账本中出现其他币种账户（例如导入的旧数据），该账户**不得进入 `SUM`**，必须返回 `CURRENCY_NOT_SUPPORTED` 或在导入报告中标记为"未授权币种、已排除"；**禁止静默混币求和**。`currency` 字段本身不参与换算，MVP 不做任何汇率折算。

即：**负债账户不再单独判断 `owed`，直接累加带符号余额**。`owed` 仍作为**展示用派生值**保留（信用卡详情页"应还金额"），但**不参与**净资产公式。

| 派生展示值 | 定义 | 用途 |
| --- | --- | --- |
| `owed(a)` | `max(0, -balance(a))` | UI「应还金额」 |
| `available_credit(a)` | `credit_limit_minor + balance(a)`（仅 `kind='credit_card'`） | UI「可用额度」；> `credit_limit_minor` 时提示"超额还款" |
| `overpaid(a)` | `max(0, balance(a))`（仅负债类） | UI「多还金额」 |

## 1. 金额表示

### 1.1 存储与类型

| 规则 | 值 |
| --- | --- |
| 存储类型 | PG `BIGINT` / SQLite `INTEGER`（64 位），单位：最小货币单位 |
| Dart 类型 | `int`（64 位） |
| Python 类型 | `int`（Python 原生大整数，DB 层映射 `BigInteger`） |
| 显示 | `formatMoney(int minor, {String symbol = '¥', int scale = 2})` |
| 解析 | 字符串 → 整数：按小数点拆分，最多 `scale` 位小数，多余位**截断而非四舍五入**，UI 明确提示 |
| 禁止 | `double` / `float` / `Decimal` 参与账务加减（`Decimal` 仅允许用于导出字符串格式化） |

### 1.2 金额边界

| 项 | 值 |
| --- | --- |
| 单笔上限 | `10^13` 分（1000 亿元），超出返回 `AMOUNT_OUT_OF_RANGE` |
| 下限 | `1` 分（退款、零值手续费除外；手续费允许 `0`） |
| 聚合溢出 | 单账户聚合总额必须 ≤ `9.2×10^18`（int64 上限）。写入前预估 `Σ已存在金额 + 新增金额`，超出返回 `AGGREGATE_OVERFLOW` |

### 1.3 币种与量纲（MVP 单币种强制）

| 规则 | 值 |
| --- | --- |
| MVP 允许的 `currency` | 仅 `CNY` |
| MVP 允许的 `currency_scale` | 仅 `2` |
| 校验位置 | **客户端 + 服务端都必须校验**；客户端在表单层与 domain 层各一次 |
| 违反时错误码 | `CURRENCY_NOT_SUPPORTED`（400） |
| 净资产求和范围（INV-08） | **仅** `currency='CNY' AND currency_scale=2` 的账户可进入 `SUM`；其他币种账户必须拒绝或隔离，**禁止静默参与求和** |
| 预留字段 | 所有业务表与 DTO 必须包含 `currency` + `currency_scale`，即使 MVP 恒为 `CNY/2` |
| 多币种（P2） | 引入 `exchange_rate_e8`（×10⁸ 整数）与折算规则，**金额始终为整数最小单位**；折算 `amount_minor × rate_e8 / 10^8`，整数除法 + `round half up` |

## 2. 账户类型与符号语义

| 类型 `kind` | 语义 | 余额符号 | 净资产贡献 | 是否负债类 |
| --- | --- | --- | --- | --- |
| `cash` | 现金 | 正 = 持有 | `+balance` | 否 |
| `debit_card` | 储蓄卡 | 正 = 持有 | `+balance` | 否 |
| `e_wallet` | 电子钱包 | 正 = 持有 | `+balance` | 否 |
| `investment` | 投资 | 正 = 持有 | `+balance` | 否 |
| `credit_card` | 信用卡 | **负 = 欠款** | `+balance`（负即减少） | 是 |
| `loan` | 借款 | **负 = 欠款** | `+balance`（负即减少） | 是 |

> 关键：**净资产贡献对全部类型统一为 `+balance`**（符号已在记账时体现）。差异只体现在 UI 文案（"余额"vs"应还"）与 `available_credit` 派生值。

**信用卡语义**：

1. 初始 `opening_balance = 0`；刷卡支出使 `balance -= amount`（负债增加）。
2. 还款 = 从 `debit_card` 转账到信用卡：转出方 `-amount`、信用卡 `+amount`，信用卡余额向 0 回升。
3. `available_credit = credit_limit + balance`（`balance ≤ 0` 时正确；`balance > 0` 表示超额还款）。
4. `owed = max(0, -balance)`（**仅展示**）。
5. 信用卡支出不得因余额不足拦截，只提示"本次刷卡后可用额度将为 X"。
6. 禁止从信用卡转出（`TRANSFER_FROM_CREDIT_CARD_NOT_SUPPORTED`，R-TR-06）。

## 3. 交易类型与资金流向（Effects）

一笔记录对账户的影响统一抽象为 `Effect { account_id, delta_minor, local_date }`。

| 记录 `kind` | 执行主体 | `primary_account` | 其他 | 效果 |
| --- | --- | --- | --- | --- |
| `expense` | 记账 | `account_id` | `category_id` | `delta = -amount` |
| `income` | 记账 | `account_id` | `category_id` | `delta = +amount` |
| `refund` | 从原支出发起 | `account_id`（入账账户） | `related_transaction_id` | `delta = +amount`；原交易 `refunded_minor += amount` |
| `transfer` | 记账 | `from_account_id` | `to_account_id` | `from: -amount`，`to: +amount`（净值 0） |
| 手续费（`expense` + `source_transfer_id`） | 随转账生成 | `from_account_id` | `category_id`（手续费分类） | `delta = -fee_minor`，计入支出统计 |

> **设计决策 D-AC-01（不变）**：转账与手续费拆成两条记录。手续费属于"支出"，需要在统计中体现；若并入转账会破坏 INV-03 的清晰性。
> **D-AC-02（新增）**：`transfers.fee_minor` 是**冗余信息**，唯一真值是手续费交易的 `amount_minor`。二者必须一致（INV-10），冲突时以**手续费交易**为准并修正 `fee_minor`（服务端自动修正并记审计）。
> **D-AC-03（新增）**：余额聚合时，手续费**只**通过 `transactions`（`kind='expense'`）计入，`transfers.fee_minor` 不再重复扣减。

## 4. 退款规则

| ID | 规则 |
| --- | --- |
| R-RF-01 | 只能对 `kind='expense'` 且未删除的交易发起退款 |
| R-RF-02 | `Σ(未删除退款).amount ≤ x.amount`，超出即 `REFUND_EXCEEDS_ORIGINAL` |
| R-RF-03 | 退款可多次、可部分；退款金额 `> 0` |
| R-RF-04 | 退款入账账户默认 = 原交易账户，可改为其他账户（同币种） |
| R-RF-05 | 退款不改写原交易的账户与分类；`refunded_minor` 是**派生缓存**，必须可由退款记录重算（INV-09），**禁止**从客户端提交值与合并结果采纳 |
| R-RF-06 | 原交易存在未删除退款时，删除原交易 → `TRANSACTION_HAS_REFUNDS`（409，提示"需先删除 N 笔退款"） |
| R-RF-07 | 删除退款时，原交易 `refunded_minor` 减少 |
| R-RF-08 | 统计口径：分类支出净额 = `Σ expense.amount − Σ refund.amount`（退款继承原交易分类与 `occurred_local_date`？**否**：退款使用自身的 `occurred_local_date`，见 §7.3） |
| R-RF-09 | 退款交易自身的 `occurred_local_date` 默认 = 发起退款当天的本地日期，可改 |
| R-RF-10 | 退款金额不得超过原交易金额 **减去** 其他未删除退款之和（服务端在事务内 `SELECT ... FOR UPDATE` 校验） |
| **R-RF-11** | 退款**不计入收入**：只作为原消费分类的负向支出调整（减少退款发生月的支出净额），不得生成 `income` 记录，也不得计入「本月收入」 |
| **R-RF-12** | 退款**不得改变**原交易的 `occurred_at`、`occurred_local_date`、`amount_minor`、`category_id`；原交易日期永久保留，退款不得触发任何历史月份的重新归类或重算 |

## 5. 转账规则

| ID | 规则 |
| --- | --- |
| R-TR-01 | `from ≠ to`，否则 `TRANSFER_SAME_ACCOUNT` |
| R-TR-02 | `amount > 0`，`fee_minor ≥ 0` |
| R-TR-03 | 同币种且同 `currency_scale`（MVP 均为 CNY/2），否则 `CURRENCY_MISMATCH` |
| R-TR-04 | 转出余额不足：允许透支，UI 提示 |
| R-TR-05 | 转账本体不参与收入/支出统计；手续费参与 |
| R-TR-06 | 禁止从 `credit_card` 转出，返回 `TRANSFER_FROM_CREDIT_CARD_NOT_SUPPORTED` |
| R-TR-07 | 删除转账：同事务软删除其手续费交易（D-04 同步规则） |
| R-TR-08 | 转账两条效果必须原子落库，不允许只落一侧（INV-11） |
| R-TR-09 | `fee_minor > 0` 时必须生成手续费交易，且 `fee_transaction_id` 回填（INV-10） |
| R-TR-10 | `fee_minor = 0` 时 `fee_transaction_id` 必须为 NULL（不得生成 0 元交易） |
| R-TR-11 | 转入信用卡 = 还款（合法）；转出信用卡 = 取现（禁止） |

## 6. 余额计算

```
balance(a, atDate) =
    a.opening_balance_minor
  + Σ { t.amount_minor | t.kind = 'income',  t.account_id = a.id, t.occurred_local_date ≤ atDate, t.deleted_at IS NULL }
  − Σ { t.amount_minor | t.kind = 'expense', t.account_id = a.id, t.occurred_local_date ≤ atDate, t.deleted_at IS NULL }
  + Σ { t.amount_minor | t.kind = 'refund',  t.account_id = a.id, t.occurred_local_date ≤ atDate, t.deleted_at IS NULL }
  − Σ { tr.amount_minor | tr.from_account_id = a.id, tr.occurred_local_date ≤ atDate, tr.deleted_at IS NULL }
  + Σ { tr.amount_minor | tr.to_account_id   = a.id, tr.occurred_local_date ≤ atDate, tr.deleted_at IS NULL }
```

**实现要求**

1. 余额是**派生值**，不在 `accounts` 存储为真值（Q-09 已决：不加缓存列）。
2. 计算基于 `occurred_local_date`（本地日期锚点），**不**基于 `occurred_at` 换算，也**不**基于创建时间。
3. 聚合必须一次查询完成（Drift 自定义查询 / 服务端 `UNION ALL`），不得 N+1。
4. 手续费只经 `transactions` 计入，`transfers.fee_minor` 不重复扣减（D-AC-03）。
5. `atDate` 为 `YYYY-MM-DD` 字符串（字典序即时间序），避免任何时区换算。

## 7. 统计口径

### 7.1 核心指标

| 指标 | 定义（全部基于 `occurred_local_date`） |
| --- | --- |
| 本月收入 | `Σ income`（本月，未删除） |
| 本月支出 | `Σ expense`（含手续费交易）− `Σ refund`（本月） |
| 本月结余 | 收入 − 支出 |
| 分类支出 | 按 `category_id` 归并；二级分类计入其一级父分类；退款按**其自身** `category_id`（默认继承原交易）归并 |
| 净资产 | INV-08 |
| 预算已用 | 该预算覆盖范围（总额 / 分类子树）的当月支出净额 |

### 7.2 边界与开关

- 默认排除 `deleted_at IS NOT NULL`。
- **归档账户**（`is_archived=true`）：历史交易**默认计入**统计；UI 提供"隐藏归档账户"开关（本地视图过滤，不改变数据）。
- **`include_in_net_worth=false` 的账户**：计入收支统计，但**不计入净资产**（INV-08 的 `counted` 集合）。
- 月边界：直接使用 `period_start`（`YYYY-MM-01`）与下月 1 日做字符串比较，无需时区换算。

### 7.3 退款的时间归属（明确化）

| 选项 | 语义 | 采用 |
| --- | --- | --- |
| A. 计入原交易月份 | 冲减原月支出 | 否 |
| **B. 计入退款自身月份** | 当月支出减少 | **是** |

理由：与"发生在哪一天就影响哪一天"的直觉一致；跨月退款不回溯修改历史月份的已出报表。原交易详情页仍展示"已退款 X / Y"（INV-09），但月度统计只看退款自己的日期。

> **退款不是收入（R-RF-11）**：「本月收入」只统计 `kind='income'`；退款只冲减支出，不得作为收入参与结余、预算或报表。原交易的日期、金额与分类是**不可变历史事实**（R-RF-12），退款只能新增记录，不能改写原记录。

## 8. 分类结算与继承

- 退款默认继承原交易的 `category_id`；原分类已删除时仍按存储 id 统计，UI 显示 `category_name_snapshot`。
- 删除分类不改变历史交易指向；交易保留 `category_id`，展示用快照名。
- 分类两级限制：`parent_id` 只能指向 `parent_id IS NULL` 的分类（`CATEGORY_DEPTH_EXCEEDED`）。

## 9. 时间与周期

### 9.1 双锚点模型（D-05）

| 字段 | 含义 | 谁写 | 是否随用户改时区变化 |
| --- | --- | --- | --- |
| `occurred_at` | 绝对时刻（UTC） | 客户端写入时固化 | 否 |
| `occurred_local_date` | **本地账务日期**（`YYYY-MM-DD`） | 客户端写入时按当时时区计算并固化 | **否（永不自动改变）** |
| `occurred_tz` | 记账时的 IANA 时区名 | 客户端 | 否 |
| `occurred_offset_minutes` | 记账时的 UTC 偏移（分钟） | 客户端 | 否 |
| `users.time_zone` / `app_settings.time_zone` | 当前生效时区 | 用户设置 | 是（只影响新记录与展示） |

**强制规则**

| ID | 规则 |
| --- | --- |
| T-01 | 新增记录时：`occurred_local_date` = `(occurred_at + occurred_offset_minutes)` 的日期部分；三者必须自洽，服务端校验不符返回 `TIME_ANCHOR_MISMATCH` |
| T-02 | 用户修改时区**不得**重算任何历史记录的 `occurred_local_date` |
| T-03 | 用户修改交易时间时，同步重算该记录的 `occurred_local_date`/`occurred_tz`/`offset`（一次编辑一次计算） |
| T-04 | 统计、预算、月边界、日小计、周报**一律**使用 `occurred_local_date`；`occurred_at` 仅用于排序 tie-break 与展示精确时间 |
| T-05 | 时区库：`timezone` 包（IANA），**禁止**自实现偏移算法（D-09） |

### 9.2 DST 处理（gap / fold）

| 情形 | 规则 | 示例 |
| --- | --- | --- |
| **DST gap**（时钟前跳，某本地时刻不存在） | 取跳变后第一个有效时刻，并在 UI 提示"该时间因夏令时不存在，已顺延到 HH:mm" | 美国 2026-03-08 02:30 不存在 → 顺延为 03:00 EDT（即 UTC 07:00），`offset_minutes` 记为 **-240** |
| **DST fold**（时钟回拨，某本地时刻出现两次） | 取**较早**一次（即第一次出现，较大偏移侧），UI 标注"该时间出现两次，已取第一次" | 美国 2026-11-01 01:30 出现两次 → 取 01:30 EDT（`-4h`，UTC 05:30） |
| 测试要求 | gap/fold 各至少 2 个用例，Dart 与 Python 实现必须给出**同一**结果（共享夹具 `tests/fixtures/dst_cases.json`） | — |
| 时区数据库版本 | 随 `timezone` 包升级；升级后**不**回溯历史记录的 `occurred_local_date` | — |

### 9.3 其他周期

| 项 | 规则 |
| --- | --- |
| 预算周期 | MVP 自然月；`period_start` 存当月 1 日（本地日期口径） |
| 周起始日 | 由 `app_settings.week_start`（1=周一 / 7=周日）决定，仅影响统计分组与日历展示 |
| 账单日/还款日 | `statement_day`、`repayment_day ∈ [1,28]`（避免月末缺日）；MVP 不自动生成还款交易 |

## 10. 编辑与删除的影响

| 操作 | 对余额 | 对统计 | 同步 |
| --- | --- | --- | --- |
| 编辑金额 | 派重重算 | 重算 | `local_revision+1`，Outbox upsert（`base_version` 取 `sync_base_version`） |
| 编辑账户 | 原账户效果消失、新账户效果出现 | 重算 | 同上 |
| 编辑时间 | 锚点三字段一并重算 | 归属日期改变 | 同上 |
| 软删除 | 该记录效果消失 | 减少 | Outbox `operation=delete`（`deleted_at` 非空） |
| 恢复 | 效果恢复 | 恢复 | Outbox upsert + `restore_epoch+1` + 必带 `base_version`（SYNC §9 D-05） |

> **重要**：余额完全派生，编辑/删除不需要"补偿记录"，只需重算。

## 11. 计算精度与舍入

| 场景 | 规则 |
| --- | --- |
| 金额解析 | 截断多余小数位（不四舍五入），并提示 |
| 百分比（预算进度） | 整数做除法，展示四舍五入到 0.1%；分母为 0 时显示 "—" |
| 图表 | 展示层允许 `double`，但不得回写为金额 |
| 多币种折算（P2） | `exchange_rate_e8`（×10⁸）；`amount_minor × rate_e8 / 10^8`，整数除法 + `round half up` |

## 12. 双端实现与共享夹具（D-04）

| 项 | 规则 |
| --- | --- |
| 规则来源 | 本文档（唯一） |
| 实现 | Dart（`packages/ledger_domain`）+ Python（`backend/app/services/accounting/`） |
| 共享夹具 | `tests/fixtures/accounting/*.json`：每份含 `cases[]`（输入账本 + 期望派生值），**Dart 与 Python 必须同时读取同一批文件** |
| 覆盖率要求 | 两套实现必须跑通 `tests/fixtures/accounting/` 下**全部**用例；任一端失败即视为不通过 |
| 一致性检查 | PHASE-17 执行"跨端派生值一致性检查"：同一账本分别用 Dart 与 Python 计算 `balance`/`net_worth`/`monthly_*`/`budget_used`，逐值比对，误差必须为 0 |
| 夹具维护 | 新增/修改规则必须先更新本文档 → 更新夹具 → 两端实现 → 测试（测试先行） |
| 禁止 | 任何一端"自己一套算法"；禁止用服务端结果反推客户端结果 |

### 12.1 夹具格式（最小约定）

```json
{
  "fixture_version": 1,
  "rule_refs": ["INV-01", "INV-08", "R-RF-02"],
  "inputs": {
    "accounts": [ { "id": "a1", "kind": "cash", "opening_balance_minor": 0, "currency": "CNY", "include_in_net_worth": true, "deleted_at": null } ],
    "categories": [],
    "transactions": [],
    "transfers": [],
    "budgets": [],
    "as_of_local_date": "2026-12-31"
  },
  "expected": {
    "balances": { "a1": 0 },
    "net_worth_minor": 0,
    "monthly": { "2026-12": { "income_minor": 0, "expense_minor": 0, "net_minor": 0 } },
    "budget_used": {}
  }
}
```

## 13. 测试要求（PHASE-08 / PHASE-14 / PHASE-17）

| 类型 | 要求 |
| --- | --- |
| 单元测试 | 每条 `R-*` 至少 1 正 1 反；每条 `INV-*` 至少 1 条属性测试 |
| 属性测试 | INV-01 ~ INV-11 随机生成 1000 组账本，全部成立 |
| 边界 | 金额 1 分、10^13 分、0、负数；退款 = 原额；多次退款累加恰好等于原额；`fee_minor=0` 不生成交易 |
| 时区 | UTC+8、UTC-5 月边界；DST gap（2026-03-08 02:30 US）；DST fold（2026-11-01 01:30 US） |
| 信用卡 | 刷卡 / 还款 / 超额还款 / 额度耗尽 / **净资产包含正余额负债账户**（INV-08 修正点） |
| 跨端 | 同一夹具在 Dart 与 Python 输出完全一致 |
| 回归 | 每个修复的 bug 增加一条用例并保留 |
