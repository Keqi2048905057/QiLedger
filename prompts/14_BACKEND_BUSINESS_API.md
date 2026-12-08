# PHASE-14 后端业务 API

| 字段 | 内容 |
| --- | --- |
| 阶段编号 | PHASE-14 |
| 阶段名称 | 后端业务 API（账务 CRUD、幂等、版本、change_log） |
| 阶段类型 | 代码 |
| 前置依赖 | PHASE-13（认证与权限可用，硬门禁） |
| 当前状态 | NOT_STARTED |

---

## 0. 开卷确认（AGENTS.md §0 强制）

| # | 动作 | 完成 |
| --- | --- | --- |
| 1 | 完整阅读 `AGENTS.md` | [ ] |
| 2 | 阅读 `management/PHASE_STATUS.md`（确认 PHASE-13 为 COMPLETED） | [ ] |
| 3 | 阅读 `management/PHASE_DEPENDENCIES.md` | [ ] |
| 4 | 阅读本提示词 §3 全部"必读文档" | [ ] |
| 5 | 阅读 `docs/ARCHITECTURE.md` §6 依赖矩阵 | [ ] |
| 6 | 填写 `management/HANDOFF_TEMPLATE.md` 第 0 节 | [ ] |

## 1. 阶段目标

1. 按冻结契约实现全部业务端点：账户、分类、交易、转账、预算、统计、导出导入。
2. 实现服务端校验（与 ACCOUNTING_RULES 一致）、幂等、版本检测、**`change_log` 写入**（增量同步的数据源）。
3. 保证与客户端"同规则、不同实现"，通过**共享夹具**验证派生值一致。

## 2. 前置依赖

- PHASE-13 `COMPLETED`（认证、权限、DB、迁移、设备 API）。
- PHASE-04 `COMPLETED`（契约冻结）。
- PHASE-08 已产出 `tests/fixtures/accounting/*.json`（共享夹具）。

## 3. 必读文档

| 文档 | 关注章节 |
| --- | --- |
| `AGENTS.md` | §0、§7 账务规范、§8 同步规范、§9 测试规范 |
| `management/PHASE_STATUS.md` / `management/PHASE_DEPENDENCIES.md` / `management/DECISION_LOG.md` | 全文（D-04 双端夹具、D-05 时间锚点） |
| `docs/API_SPEC.md` | §3 业务 API（全部）、§1.3 错误码、§7 契约测试 |
| `docs/ACCOUNTING_RULES.md` | §0 不变量（INV-08/09/10）、§4~§7、§12 共享夹具 |
| `docs/DATABASE.md` | §3.4–§3.10、§5 关键 SQL |
| `docs/SYNC_PROTOCOL.md` | §4.3 服务端判定表（**必须与 change_log 写入一致**） |
| `docs/SECURITY.md` | §3 授权、§9 输入校验 |
| `docs/TEST_PLAN.md` | §6 契约、§7 同步、§12 命令 |

## 4. 详细执行任务

| 序号 | 任务 | 要点 |
| --- | --- | --- |
| T-14-1 | 编写 models：accounts、categories、transactions、transfers、budgets、change_log、sync_conflicts、idempotency_keys | 与 DATABASE 逐字段一致 |
| T-14-2 | 生成迁移并验证 `upgrade`/`downgrade`（含循环外键 `ALTER ADD`、部分索引、`CHECK`） | — |
| T-14-3 | 实现 `accounting/validator.py`（金额、退款、转账、分类深度、信用卡转出、币种、时间锚点、手续费一致性） | 与 domain 同规则 |
| T-14-4 | 实现 `accounting/derived.py`：余额、净资产（INV-08）、`owed`、`available_credit`、`refunded_minor` 重算 | 读共享夹具 |
| T-14-5 | 实现 accounts 端点（CRUD + restore + summary） | — |
| T-14-6 | 实现 categories 端点（CRUD + 两级校验 + 系统分类保护） | — |
| T-14-7 | 实现 transactions 端点（expense/income/refund，含退款上限校验与 `refunded_minor` 重算） | — |
| T-14-8 | 实现 transfers 端点（含手续费交易联动、级联删除、**还款语义**） | 单事务；INV-10 |
| T-14-9 | 实现 budgets 端点 + `/budgets/status` | — |
| T-14-10 | 实现 stats 端点（summary/by-category/trend/by-account） | 本地日期口径 |
| T-14-11 | 实现幂等服务：`idempotency_keys`（`payload_hash`、`scope`、`batch_id`）、重放响应、`IDEMPOTENCY_MISMATCH` | SYNC O-11 |
| T-14-12 | 实现版本检测：PATCH/DELETE/restore 必须携带 `base_version`，冲突返回 409 | — |
| T-14-13 | 实现 **`change_log` 写入**（每次业务变更，同事务；`operation`/`version`/`payload` 完整） | 同步的唯一数据源 |
| T-14-14 | 实现 `server_updated_at` 在每次成功写入时更新（DB 触发器或 ORM `onupdate`） | B-13 |
| T-14-15 | 实现 export JSON/CSV 与 import JSON（`schema_version` 校验、单事务） | — |
| T-14-16 | 编写**共享夹具测试**：读取 `tests/fixtures/accounting/*.json`，断言与 Dart 输出一致 | **D-04 核心** |
| T-14-17 | 编写契约测试：每端点正常 + 错误用例，覆盖错误码表 | — |
| T-14-18 | 生成并保存 OpenAPI 快照 | `tests/contract/openapi_snapshot.json` |
| T-14-19 | 更新台账 | `management/*` |

## 5. 允许修改范围

- `backend/app/{models,schemas,services,repositories,api/v1}/**`。
- `backend/tests/**`、`backend/alembic/versions/**`。
- `tests/contract/**`。

## 6. 禁止修改范围

- 不得实现 `/sync/*` 端点（PHASE-15）。
- 不得修改认证逻辑（PHASE-13）。
- 不得修改账务规则语义（如发现不适用，登记并请求修订）。
- 不得在路由层直接拼 SQL 或操作 session（必须走 service/repository）。
- 不得在服务端"另起一套"与共享夹具不符的算法。

## 7. 技术约束

1. 所有查询强制 `user_id` 过滤。
2. 校验在 service 层完成，路由只做参数绑定。
3. 幂等：写操作必须支持 `client_op_id`；同 key 返回首次结果；不同 payload → 409。
4. 版本：实体必须有 `version`，更新 +1；`server_updated_at` 同事务更新。
5. 事务：转账与手续费、退款与原交易更新、`change_log` 写入必须同事务。
6. 金额整数；时间 UTC + 本地日期锚点，服务端校验自洽。
7. 错误必须使用契约中的错误码（全部在 API_SPEC §1.3）。
8. 手续费只通过 `transactions` 计入余额（不重复扣 `transfers.fee_minor`）。

## 8. 预期交付文件

```
backend/app/models/{account,category,transaction,transfer,budget,change_log,sync_conflict,idempotency}.py
backend/app/schemas/{account,category,transaction,transfer,budget,stats,export}.py
backend/app/services/
  accounting/{validator.py,derived.py,shared_fixture_loader.py}
  {account_service,category_service,transaction_service,transfer_service,
   budget_service,stats_service,idempotency_service,change_log_service,export_service}.py
backend/app/api/v1/{accounts,categories,transactions,transfers,budgets,stats,export}.py
backend/alembic/versions/0002_business_tables.py
backend/tests/
  api/{test_accounts,test_categories,test_transactions,test_transfers,test_budgets,
       test_stats,test_idempotency,test_export,test_openapi_snapshot}.py
  unit/test_shared_fixture.py        # 读取 tests/fixtures/accounting/*.json
  integration/test_change_log.py
tests/contract/openapi_snapshot.json
```

## 9. 验收标准

1. 全部端点契约测试通过（正常 + 错误）。
2. 幂等：同 `client_op_id` 重复 POST 返回首次结果，数据不变；同 id 不同 payload → 409。
3. 版本冲突返回 409 且数据未被覆盖；`server_updated_at` 每次写入更新。
4. 退款超限返回 400 `REFUND_EXCEEDS_ORIGINAL`；分类三级返回 400 `CATEGORY_DEPTH_EXCEEDED`。
5. 删除有退款的交易返回 409 `TRANSACTION_HAS_REFUNDS`。
6. 信用卡转出返回 400 `TRANSFER_FROM_CREDIT_CARD_NOT_SUPPORTED`；还款（资产→信用卡）成功。
7. **每次变更写入 `change_log`**（断言 `seq` 递增、payload 完整、同事务回滚）。
8. 非 CNY 币种 → 400 `CURRENCY_NOT_SUPPORTED`；时间锚点不自洽 → 400 `TIME_ANCHOR_MISMATCH`；手续费不一致 → 400 `FEE_INCONSISTENCY`。
9. **共享夹具全部通过**，且与 Dart 输出逐值一致（至少覆盖 INV-01/08/09/10）。
10. 服务端统计与 domain 在 100 组随机数据上结果一致。
11. 导出 JSON 可被导入且往返等价。
12. OpenAPI 快照与 API_SPEC 字段一致。

## 10. 测试要求

```bash
cd backend
python -m pytest -q --cov=app --cov-report=term-missing
python -m pytest tests/unit/test_shared_fixture.py -q
python -m pytest tests/api -q
python -m pytest tests/api/test_openapi_snapshot.py -q
cd backend && python -m pytest ../tests/contract -q
```

附通过数量、失败说明、覆盖率。

## 11. 人工确认事项

1. 删除是否一律软删（建议是）。
2. 导出是否包含软删除记录（建议可选参数）。
3. 统计端点是否暴露给客户端 UI（当前仅用于一致性校验）。
4. Q-16 手续费一致性是否加触发器兜底。

## 12. 失败处理要求

- 若与 domain 规则不一致：以 ACCOUNTING_RULES 为准，修正服务端。
- 若某端点难以幂等：改用 `client_op_id` 必填，拒绝无幂等键的写请求。
- 若契约与实现冲突：先改文档再改代码，并登记。
- 若共享夹具失败：**必须**修正实现，不得修改夹具迁就实现（除非夹具本身违反规则文档，且需人工确认）。

## 13. 阶段完成条件

1. §9 全部满足。
2. 覆盖率 `services` ≥ 85%。
3. 契约快照已保存；共享夹具测试通过。
4. 测试命令已实际运行，输出入交接单。
5. PHASE_STATUS 更新。

## 14. 下一阶段交接要求

- 交接单需提供：端点实现清单、错误码覆盖表、幂等与版本实现说明、`change_log` 写入点、共享夹具覆盖清单。
- PHASE-15 依赖 `change_log`、幂等机制与设备撤销语义。
