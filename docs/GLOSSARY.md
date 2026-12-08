# Ledger 术语表（GLOSSARY）

> 所有文档、代码标识符、API 字段都必须使用本表定义的术语。出现同义词时以本表为准，并在评审时纠正。

| 术语 | 英文标识 | 定义 | 禁止混用 |
| --- | --- | --- | --- |
| 账户 | Account | 承载资金余额的容器（现金、银行卡、信用卡、电子钱包等） | 卡包、钱包（可为 UI 文案，代码中仍用 account） |
| 分类 | Category | 收入/支出的业务归类，最多两级（`parent_id`） | 类型、标签 |
| 交易 | Transaction | 一次资金变动事件，`kind` 取值 `expense` / `income` / `refund` | 账单（UI 文案可用"账单"指列表项） |
| 转账 | Transfer | 两个账户之间的资金移动，不产生收入或支出 | 转入/转出（作为 `direction` 使用） |
| 手续费 | `fee_minor` | 转账附带的费用，**独立生成一笔 `expense` 交易**；`fee_minor` 必须与该交易 `amount_minor` 相等（INV-10） | 手续费金额、charge |
| 退款 | Refund | 冲减原交易的负向交易，必须 `related_transaction_id` 指向原交易 | 撤销、冲正 |
| **还款** | Repayment | 从资产账户向信用卡账户的转账，**不是**收入/支出；支持全额/部分/超额（PRD FR-13） | 支出、还贷 |
| 预算 | Budget | 针对某周期（MVP 为月）的支出额度，可总额或按分类 | 限额 |
| 金额 | amount_minor | 以最小货币单位表示的整数金额（CNY 为"分"） | amount（原生浮点） |
| 货币 | currency | ISO 4217 三位代码，MVP 固定 `CNY` | 币种（UI 可） |
| 最小货币单位 | minor unit | 金额的最小整数单位，`amount_minor` | — |
| 余额 | balance | 派生值：`opening_balance_minor + Σ变动量`，不落库为真值 | 结余（UI 可） |
| 期初余额 | opening_balance_minor | 账户创建时的初始资金 | 初始余额 |
| 净资产 | net worth / `net_worth` | **`Σ_{计入净资产且未删除} balance`**（带符号直接求和，ACCOUNTING_RULES INV-08）；负债账户余额本身为负贡献，**不得**再用 `max(0,-balance)` 二次扣减 | 总资产、资产合计、`Σ资产 − Σ负债应还`（v1.0 废弃口径） |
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
| **本地日期锚点** | `occurred_local_date` | 记账时固化的本地账务日期（`YYYY-MM-DD`）；**历史日期不随用户改时区而变化**；所有日/月/周分组以此为准 | 用 `occurred_at` 运行时换算 |
| **服务端版本** | `version` | 服务端权威记录版本，每次服务端成功写入 +1；客户端只读镜像 | 本地版本 |
| **本地修订** | `local_revision` | 客户端本地编辑次数计数器，仅用于 UI 刷新与乐观更新，**不参与冲突判定** | 版本 |
| **同步基线** | `sync_base_version` | 客户端记录"上次与服务端对齐时的 version"，推送时作为 `base_version` | `version` |
| **服务端更新时间** | `server_updated_at` | 服务端生成的写入时间，**LWW 唯一仲裁基准** | 客户端 `updated_at` |
| **变更序号** | `change_log.seq` / `cursor` | 服务端 `change_log` 的全局单调序号，增量拉取唯一依据 | offset 分页 |
| **三向合并** | three-way merge | 用 `base_payload` + `local_payload` + `server_payload` 判断各字段是否被单侧修改 | 二路覆盖 |
| **折叠** | outbox coalescing | 同一实体的多条待推送 op 合并为一条，须满足 SYNC §3.4 全部条件 | 简单去重 |
| **恢复纪元** | `restore_epoch` | 实体"删除→恢复"的累计次数，用于阻止恢复被折叠成永久删除 | — |
| **F 级字段** | financial fields | 金额/账户/币种/交易类型/账务明细等强一致字段，**禁止自动合并** | 弱一致字段 |
| **派生值** | derived value | 由其他数据重算得出的值（`refunded_minor`、余额、统计、`owed`、`available_credit`），**不得作为合并依据** | 真值 |
| **匿名本地用户** | `local_user_uuid` | 未登录时本地数据归属标识，UUIDv7，登录后批量改写为账号 id | — |
| **信用卡应还** | `owed_minor` | `max(0, -balance)`，**仅展示**，不参与净资产公式 | 欠款余额 |
| **可用额度** | `available_credit_minor` | `credit_limit_minor + balance` | 信用额度 |
| **待同步** | pending | 本地已写入但尚未推送成功；UI 角标与同步状态计数均指此义 | 未上传、离线态 |
| **冲突中心** | conflict center | 逐条处理同步冲突的页面（P19）；冲突权威在服务端 | 冲突列表 |
| **需求编号** | requirement ID | `FR-XX-Y` 原子需求、`AC-FRXX-Y` 其验收用例；只增不改号 | 需求号 |
| **MVP 边界** | MVP scope | `docs/PRD.md` §6 的 P0 列表；`PROJECT_PLAN` §8 为其镜像 | 功能清单 |