# Ledger 术语表（GLOSSARY）

> 所有文档、代码标识符、API 字段都必须使用本表定义的术语。出现同义词时以本表为准，并在评审时纠正。

| 术语 | 英文标识 | 定义 | 禁止混用 |
| --- | --- | --- | --- |
| 账户 | Account | 承载资金余额的容器（现金、银行卡、信用卡、电子钱包等） | 卡包、钱包（可为 UI 文案，代码中仍用 account） |
| 分类 | Category | 收入/支出的业务归类，最多两级（`parent_id`） | 类型、标签 |
| 交易 | Transaction | 一次资金变动事件，`kind` 取值 `expense` / `income` / `refund` | 账单（UI 文案可用"账单"指列表项） |
| 转账 | Transfer | 两个账户之间的资金移动，不产生收入或支出 | 转入/转出（作为 `direction` 使用） |
| 退款 | Refund | 冲减原交易的负向交易，必须 `related_transaction_id` 指向原交易 | 撤销、冲正 |
| 预算 | Budget | 针对某周期（MVP 为月）的支出额度，可总额或按分类 | 限额 |
| 金额 | amount_minor | 以最小货币单位表示的整数金额（CNY 为"分"） | amount（原生浮点） |
| 货币 | currency | ISO 4217 三位代码，MVP 固定 `CNY` | 币种（UI 可） |
| 最小货币单位 | minor unit | 金额的最小整数单位，`amount_minor` | — |
| 余额 | balance | 派生值：`opening_balance_minor + Σ变动量`，不落库为真值 | 结余（UI 可） |
| 期初余额 | opening_balance_minor | 账户创建时的初始资金 | 初始余额 |
| 净资产 | net worth | Σ(资产账户余额) − Σ(负债账户应还) | 总资产 |
| 负债账户 | liability account | `type = credit_card` 或 `loan`，余额为负表示欠款 | — |
| 软删除 | soft delete | 置 `deleted_at`，数据保留、参与同步 | 级联删除（禁止） |
| 回收站 | recycle bin | 已软删除记录的浏览与恢复入口 | — |
| Outbox | outbox | 客户端本地待推送变更队列 | 队列、缓冲区 |
| 游标 | cursor / `server_seq` | 服务端单调递增变更序号，用于增量拉取 | offset 分页（仅用于列表 API） |
| 幂等键 | `client_op_id` | 客户端为每次写操作生成的 UUID，用于服务端去重 | 请求 ID（不等价） |
| 版本 | version | 记录级整数，每次变更 +1，用于乐观锁 | 序号 |
| 冲突 | conflict | 推送 `base_version` 与服务端 `version` 不一致且无法自动合并 | 覆盖 |
| 变更日志 | change log | 服务端记录的可增量下发的变更集合 | 审计日志 |
| 审计日志 | audit log | 安全与追踪用途的操作记录，不参与同步 | 变更日志 |
| UoW | Unit of Work | 一次业务操作的本地事务边界（业务写入 + Outbox 入队） | — |
| 可追溯的账务不变量 | ledger invariant | 恒成立且可被测试断言的等式，如余额等式 | — |
| 设备 | Device | 客户端实例，注册后获得 `device_id`，用于同步来源与冲突归属 | 客户端 |
| 会话 | Session | Refresh Token 对应的服务端会话，可单独撤销 | 登录态 |
| 时间戳 | `*_at` | 一律存储 UTC（`TIMESTAMPTZ` / millisSinceEpoch），展示按本地时区 | 本地时间存储（禁止） |