# PHASE-11 交易管理

| 字段 | 内容 |
| --- | --- |
| 阶段编号 | PHASE-11 |
| 阶段名称 | 交易管理（收入/支出/转账/退款/软删除） |
| 阶段类型 | 代码 |
| 前置依赖 | PHASE-08、PHASE-09、PHASE-10 COMPLETED |

---

## 1. 阶段目标

1. 实现四类资金记录的完整闭环：收入、支出、转账（含手续费）、退款。
2. 实现账单列表（分组、日小计、筛选、搜索）、详情、编辑、软删除与回收站恢复。
3. 保证"写入 → 余额 → 统计"链路端到端正确（与 domain 完全一致）。

## 2. 前置依赖

- PHASE-08 `COMPLETED`（账务引擎已通过独立测试，**这是硬门禁**）。
- PHASE-09 `COMPLETED`（本地库可用）。
- PHASE-10 `COMPLETED`（账户与分类可用）。

## 3. 必读文档

- `docs/PRD.md` FR-03/04/05/06。
- `docs/ACCOUNTING_RULES.md` §3-§5、§10（编辑与删除影响）。
- `docs/DATABASE.md` §3.6、§3.7。
- `docs/SYNC_PROTOCOL.md` §9 删除传播、§8 依赖顺序（转账 + 手续费）。
- `docs/UI_UX_SPEC.md` 账单列表、记账页、转账页、退款页。

## 4. 详细执行任务

| 序号 | 任务 | 要点 |
| --- | --- | --- |
| T-11-1 | 实现记账 Modal（支出/收入 Tab）：金额键盘、账户、分类、时间、备注 | ≤4 步完成 |
| T-11-2 | 实现"再记一笔"（保留账户与分类） | |
| T-11-3 | 实现转账表单（转出/转入账户、交换按钮、手续费、手续费分类） | 同账户拦截 |
| T-11-4 | 实现转账创建：在同事务内写 transfer + fee transaction + 两条 outbox | R-TR-08 |
| T-11-5 | 实现退款表单（从支出详情发起，默认剩余可退） | R-RF-02 校验 |
| T-11-6 | 实现退款创建：写 refund transaction + 更新原交易 `refunded_minor` | 同事务 |
| T-11-7 | 实现账单列表（按日分组、日小计、类型/账户/分类筛选、关键字搜索） | 分页懒加载 |
| T-11-8 | 实现账单详情页（含退款记录、编辑/退款/删除操作） | |
| T-11-9 | 实现编辑交易（金额/账户/分类/时间/备注）并保持版本递增 | |
| T-11-10 | 实现删除：软删除 + SnackBar 撤销 + 回收站 | |
| T-11-11 | 实现回收站页（列表、恢复、清空确认） | |
| T-11-12 | 实现删除保护：原交易有退款时拒绝；转账删除级联手续费 | PRD FR-05-4、R-TR-07 |
| T-11-13 | 实现交易 UseCase 与 Provider（含乐观 UI：先本地写后刷新） | |
| T-11-14 | 实现交易列表查询优化（索引验证，1000 条滚动流畅） | |
| T-11-15 | 编写集成测试：四类交易 + 余额一致性 + 删除恢复 | |

## 5. 允许修改范围

- `client/apps/ledger_app/lib/presentation/pages/transactions/**`、`compose/**`、`trash/**`。
- `client/apps/ledger_app/lib/application/transaction/**`、`transfer/**`、`refund/**`。
- `client/apps/ledger_app/lib/presentation/widgets/transaction/**`。
- `client/packages/ledger_data`（仅补充必要 DAO 查询，需记录）。

## 6. 禁止修改范围

- 不得实现首页统计、图表、预算（PHASE-12）。
- 不得实现同步推送/拉取（PHASE-15）。
- 不得修改账务规则（domain 中已实现的部分只能调用）。
- 不得绕过 Outbox 直接写库。

## 7. 技术约束

1. 所有金额计算调用 domain；UI 不得自行累加。
2. 转账、退款必须原子写（事务）。
3. 删除必须软删除并写入 outbox（`deleted_at`）。
4. 退款金额上限由 domain 校验，UI 二次提示。
5. 时间默认当前，存储 UTC。
6. 列表使用 Drift 分页查询（limit/offset 或 keyset），禁止一次性全量加载。

## 8. 预期交付文件

```
lib/presentation/pages/
  compose/{transaction_compose_sheet,transfer_form,refund_form}.dart
  transactions/{transaction_list_page,transaction_detail_page}.dart
  trash/trash_page.dart
lib/presentation/widgets/transaction/
  amount_keypad.dart  transaction_tile.dart  transaction_group_header.dart
  filter_bar.dart  refund_summary.dart
lib/application/
  transaction/{transaction_usecases.dart,transaction_providers.dart}
  transfer/transfer_usecases.dart
  refund/refund_usecases.dart
test/integration/
  transaction_flow_test.dart  transfer_flow_test.dart  refund_flow_test.dart
  delete_restore_test.dart  balance_consistency_test.dart
```

## 9. 验收标准

1. 四类记录均可在双端创建、查看、编辑、删除。
2. 转账后两个账户余额正确，净资产不变（手续费除外）。
3. 退款后原交易显示"已退款 X / Y"，再次超额退款被拒。
4. 删除含退款的原交易被拒，提示明确。
5. 删除转账后其手续费交易同时消失。
6. 日小计 = 当日收入 − 当日支出，与列表明细一致。
7. 筛选与搜索组合结果正确。
8. 软删除后列表消失、回收站可见、恢复后回原位。
9. 1000 条数据下列表首屏 ≤ 300ms，滚动 ≥ 55fps。
10. 每次写操作均生成对应 Outbox（含转账的两条）。

## 10. 测试要求

```bash
flutter analyze
flutter test test/integration/transaction_flow_test.dart
flutter test test/integration/transfer_flow_test.dart
flutter test test/integration/refund_flow_test.dart
flutter test test/integration/balance_consistency_test.dart
flutter test
```

必测：超额退款、删除保护、级联删除手续费、撤销删除、跨月边界记录的归属月份。

## 11. 人工确认事项

1. 转账手续费是否强制选择分类（建议默认"手续费"系统分类）。
2. 退款是否允许跨账户（建议允许）。
3. 是否提供"批量编辑分类"（建议 P1）。

## 12. 失败处理要求

- 若发现 domain 缺少能力：不得在 UI 中重写计算，回到 PHASE-08 补 API 并更新文档。
- 若列表性能不达标：检查索引与查询，必要时引入 keyset 分页。
- 若出现余额与 domain 不一致：立即定位（UI 计算 or 查询错误），不得以"四舍五入"解释。

## 13. 阶段完成条件

1. 第 9 节全部满足。
2. 集成测试与性能数据已附。
3. PHASE_STATUS 更新。

## 14. 下一阶段交接要求

- 交接单需提供：UseCase 清单、Outbox 生成规则、筛选参数、已知性能数据。
- PHASE-12 使用交易数据做统计；PHASE-15 使用 outbox 做同步。