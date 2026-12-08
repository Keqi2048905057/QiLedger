# PHASE-14 后端业务 API

| 字段 | 内容 |
| --- | --- |
| 阶段编号 | PHASE-14 |
| 阶段名称 | 后端业务 API（账务 CRUD、幂等、版本） |
| 阶段类型 | 代码 |
| 前置依赖 | PHASE-13 COMPLETED（认证与权限可用，硬门禁） |

---

## 1. 阶段目标

1. 按冻结契约实现全部业务端点：账户、分类、交易、转账、预算、统计、导出导入。
2. 实现服务端校验（与 ACCOUNTING_RULES 一致）、幂等、版本检测、变更日志写入。
3. 保证与客户端逻辑"同规则、不同实现"，通过契约测试验证。

## 2. 前置依赖

- PHASE-13 `COMPLETED`（认证、权限、DB、迁移）。
- PHASE-04 `COMPLETED`（契约冻结）。

## 3. 必读文档

- `docs/API_SPEC.md` §3 业务 API、§7 契约测试。
- `docs/ACCOUNTING_RULES.md` §4-§7（校验规则）。
- `docs/DATABASE.md` §3.4-§3.9。
- `docs/SYNC_PROTOCOL.md` §4（服务端判定表）。
- `docs/SECURITY.md` §3 授权、§9 输入校验。

## 4. 详细执行任务

| 序号 | 任务 | 要点 |
| --- | --- | --- |
| T-14-1 | 编写 models：accounts、categories、transactions、transfers、budgets、change_log、sync_conflicts、idempotency_keys | 与 DATABASE 一致 |
| T-14-2 | 生成迁移并验证 upgrade/downgrade | |
| T-14-3 | 实现 `accounting_validator`（金额、退款、转账、分类深度、信用卡限制） | 与 domain 同规则 |
| T-14-4 | 实现 accounts 端点（CRUD + restore + summary） | |
| T-14-5 | 实现 categories 端点（CRUD + 两级校验 + 系统分类保护） | |
| T-14-6 | 实现 transactions 端点（expense/income/refund，含退款上限校验） | |
| T-14-7 | 实现 transfers 端点（含手续费交易联动、级联删除） | 单事务 |
| T-14-8 | 实现 budgets 端点 + `/budgets/status` | |
| T-14-9 | 实现 stats 端点（summary/by-category/trend/by-account） | 与 ACCOUNTING_RULES §7 一致 |
| T-14-10 | 实现幂等中间件/服务：`idempotency_keys` 表、重放响应 | 与 SYNC §4 一致 |
| T-14-11 | 实现版本检测：PATCH/DELETE 必须携带 `base_version`，冲突返回 409 VERSION_CONFLICT | |
| T-14-12 | 实现 change_log 写入（每次业务变更） | payload 为完整快照 |
| T-14-13 | 实现 export JSON/CSV 与 import JSON（schema_version 校验、单事务） | |
| T-14-14 | 编写契约测试：每个端点正常 + 错误用例 | 覆盖错误码表 |
| T-14-15 | 编写一致性测试：相同数据集，服务端统计结果与 domain 计算结果一致 | 关键 |
| T-14-16 | 生成并保存 OpenAPI 快照 | tests/contract/ |

## 5. 允许修改范围

- `backend/app/{models,schemas,services,repositories,api/v1}/**`、`backend/tests/**`、`backend/alembic/versions/**`。

## 6. 禁止修改范围

- 不得实现 `/sync/*` 端点（PHASE-15）。
- 不得修改认证逻辑（PHASE-13）。
- 不得修改账务规则的语义（如发现不适用，登记并请求修订）。
- 不得在路由层直接拼 SQL 或直接操作 session（必须走 service/repository）。

## 7. 技术约束

1. 所有查询强制 `user_id` 过滤。
2. 校验在 service 层完成，路由层只做参数绑定。
3. 幂等：写操作必须支持 `client_op_id`；同 key 返回首次结果。
4. 版本：实体必须有 `version`，更新 +1。
5. 事务：转账与手续费、退款与原交易更新必须单事务。
6. 金额整数；时间 UTC。
7. 错误必须使用契约中的错误码。

## 8. 预期交付文件

```
backend/app/models/{account,category,transaction,transfer,budget,change_log,sync_conflict,idempotency}.py
backend/app/schemas/{account,category,transaction,transfer,budget,stats,export}.py
backend/app/services/{accounting_validator,account_service,category_service,
                      transaction_service,transfer_service,budget_service,
                      stats_service,idempotency_service,change_log_service,export_service}.py
backend/app/api/v1/{accounts,categories,transactions,transfers,budgets,stats,export}.py
backend/tests/{test_accounts,test_categories,test_transactions,test_transfers,
               test_budgets,test_stats,test_idempotency,test_export,
               test_consistency_with_domain}.py
tests/contract/openapi_snapshot.json
```

## 9. 验收标准

1. 全部端点契约测试通过（正常 + 错误）。
2. 幂等：同 `client_op_id` 重复 POST 返回首次结果，数据不变。
3. 版本冲突返回 409 且数据未被覆盖。
4. 退款超限返回 400 REFUND_EXCEEDS_ORIGINAL。
5. 分类三级返回 400 CATEGORY_DEPTH_EXCEEDED。
6. 删除有退款的交易返回 409 TRANSACTION_HAS_REFUNDS。
7. 每次变更写入 change_log（可用测试断言 seq 递增）。
8. 服务端统计与 domain 在 100 组随机数据上结果一致。
9. 导出 JSON 可被导入且往返等价。
10. OpenAPI 快照与 API_SPEC 字段一致。

## 10. 测试要求

```bash
cd backend
python -m pytest -q --cov=app --cov-report=term-missing
python -m pytest tests/test_consistency_with_domain.py -q
# 契约快照
python -m pytest tests/test_openapi_snapshot.py -q
```

附通过数量、失败说明、覆盖率。

## 11. 人工确认事项

1. 删除是否有 HTTP DELETE 的物理语义（建议一律软删）。
2. 导出是否包含软删除记录（建议可选参数）。
3. 统计端点是否暴露给客户端 UI（当前仅用于一致性校验）。

## 12. 失败处理要求

- 若与 domain 规则不一致：以 ACCOUNTING_RULES 为准，修正服务端。
- 若某端点难以幂等：改用 `client_op_id` 必填，拒绝无幂等键的写请求。
- 若契约与实现冲突：先改文档再改代码，并登记。

## 13. 阶段完成条件

1. 第 9 节全部满足。
2. 覆盖率 services ≥ 85%。
3. 契约快照已保存。
4. PHASE_STATUS 更新。

## 14. 下一阶段交接要求

- 交接单需提供：端点实现清单、错误码覆盖表、幂等与版本实现说明、change_log 写入点。
- PHASE-15 依赖 change_log 与幂等机制。