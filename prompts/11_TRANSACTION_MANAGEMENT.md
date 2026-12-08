# PHASE-11 交易管理

| 字段 | 内容 |
| --- | --- |
| 阶段编号 | PHASE-11 |
| 阶段名称 | 交易管理（收入/支出/转账/退款/信用卡还款/软删除） |
| 阶段类型 | 代码 |
| 前置依赖 | PHASE-08、PHASE-09、PHASE-10 COMPLETED |
| 当前状态 | NOT_STARTED |

---

## 0. 开卷确认（AGENTS.md §0 强制）

| # | 动作 | 完成 |
| --- | --- | --- |
| 1 | 完整阅读 `AGENTS.md` | [ ] |
| 2 | 阅读 `management/PHASE_STATUS.md`（确认 08、09、10 为 COMPLETED） | [ ] |
| 3 | 阅读 `management/PHASE_DEPENDENCIES.md` | [ ] |
| 4 | 阅读本提示词 §3 全部"必读文档" | [ ] |
| 5 | 阅读 `docs/ARCHITECTURE.md` §6 依赖矩阵 | [ ] |
| 6 | 填写 `management/HANDOFF_TEMPLATE.md` 第 0 节 | [ ] |

## 1. 阶段目标

1. 实现五类资金记录的完整闭环：收入、支出、转账（含手续费）、退款（全额/部分）、**信用卡还款（全额/部分/超额）**。
2. 实现账单列表（分组、日小计、筛选、搜索）、详情、编辑、软删除与回收站恢复。
3. 保证"写入 → 余额 → 统计"链路端到端正确（与 domain 完全一致）。

## 2. 前置依赖

- PHASE-08 `COMPLETED`（账务引擎通过独立测试，**这是硬门禁**）。
- PHASE-09 `COMPLETED`（本地库可用，含版本双轨与 Outbox）。
- PHASE-10 `COMPLETED`（账户与分类可用，选择器可复用）。

## 3. 必读文档

| 文档 | 关注章节 |
| --- | --- |
| `AGENTS.md` | §0、§7 账务规范、§8 同步规范 |
| `management/PHASE_STATUS.md` / `management/PHASE_DEPENDENCIES.md` | 全文 |
| `docs/PRD.md` | FR-03/04/05/06/**13** |
| `docs/ACCOUNTING_RULES.md` | §3 资金流向、§4 退款、§5 转账、§0 INV-08/INV-10、§7.3 退款月份 |
| `docs/DATABASE.md` | §3.6、§3.7、§4.3、§4.4 |
| `docs/SYNC_PROTOCOL.md` | §9 删除传播、§3.4 折叠（删除→恢复） |
| `docs/API_SPEC.md` | §3.3 / §3.4（请求结构对照） |
| `docs/UI_UX_SPEC.md` | P05–P10、P18 回收站 |

## 4. 详细执行任务

| 序号 | 任务 | 要点 |
| --- | --- | --- |
| T-11-1 | 实现记账 Modal（支出/收入 Tab）：金额键盘、账户、分类、**时间（本地日期锚点四字段）**、备注 | ≤4 步完成 |
| T-11-2 | 实现"再记一笔"（保留账户与分类） | — |
| T-11-3 | 实现转账表单（转出/转入账户、交换按钮、手续费 `fee_minor`、手续费分类） | 同账户拦截；信用卡转出拦截 |
| T-11-4 | 实现转账创建：同事务写 transfer + 手续费 transaction + 两条 outbox | R-TR-08 / INV-10 |
| T-11-5 | 实现退款表单（从支出详情发起，默认剩余可退） | R-RF-02 校验 |
| T-11-6 | 实现退款创建：写 refund transaction + 重算原交易 `refunded_minor` | 同事务；派生值重算 |
| T-11-7 | **实现信用卡还款页（P10）**：应还/可用额度摘要、还款账户（过滤负债类）、金额（默认 `owed`，可改）、手续费、日期、超额警告 | FR-13 全部条目 |
| T-11-8 | 实现还款创建：作为 `transfers` 记录 + 可选手续费交易 | 不能产生收入/支出 |
| T-11-9 | 实现账单列表（按日分组、日小计、类型/账户/分类筛选、关键字搜索） | 分页懒加载 |
| T-11-10 | 实现账单详情页（含退款记录、编辑/退款/删除操作） | — |
| T-11-11 | 实现编辑交易（金额/账户/分类/时间/备注），**编辑时间时重算三锚点字段** | T-03 |
| T-11-12 | 实现删除：软删除 + SnackBar 撤销 + 回收站 | 删除写 `deleted_at` 与 outbox `operation=delete` |
| T-11-13 | 实现回收站页（列表、恢复、清空确认） | 恢复必须带 `base_version` 且 `restore_epoch+1` |
| T-11-14 | 实现删除保护：原交易有退款时拒绝；转账删除级联手续费 | FR-05-4、R-TR-07 |
| T-11-15 | 实现交易 UseCase 与 Provider（乐观 UI：先本地写后刷新） | 只增 `local_revision` |
| T-11-16 | 实现列表查询优化（索引验证，1000 条滚动流畅） | — |
| T-11-17 | 编写集成测试：五类记录 + 余额一致性 + 删除恢复 + 折叠 | SY-T15 |
| T-11-18 | 更新台账 | `management/*` |

## 5. 允许修改范围

- `client/apps/ledger_app/lib/presentation/pages/{compose,transactions,trash,repayment}/**`。
- `client/apps/ledger_app/lib/application/{transaction,transfer,refund,repayment}/**`。
- `client/apps/ledger_app/lib/presentation/widgets/transaction/**`。
- `client/packages/ledger_data`（仅补充必要 DAO 查询，需记录）。
- `client/apps/ledger_app/test/**`。

## 6. 禁止修改范围

- 不得实现首页统计、图表、预算（PHASE-12）。
- 不得实现同步推送/拉取（PHASE-15）。
- 不得修改账务规则（domain 中已实现部分只能调用）。
- 不得绕过 Outbox 直接写库。
- 不得在 UI 层计算余额或 `refunded_minor`。

## 7. 技术约束

1. 所有金额计算调用 domain；UI 不得自行累加。
2. 转账、退款、还款、级联删除必须原子写（事务）。
3. 删除必须软删除并写入 outbox（`deleted_at` 非空）。
4. 退款金额上限由 domain 校验，UI 二次提示。
5. 时间默认当前，**四锚点字段一次写入后固化**。
6. 列表使用 Drift 分页查询（limit/offset 或 keyset），禁止全量加载。
7. `refunded_minor` 只由 domain 重算，不接收表单值。

## 8. 预期交付文件

```
client/apps/ledger_app/lib/presentation/pages/
  compose/{transaction_compose_sheet,transfer_form,refund_form}.dart
  repayment/repayment_page.dart
  transactions/{transaction_list_page,transaction_detail_page}.dart
  trash/trash_page.dart
client/apps/ledger_app/lib/presentation/widgets/transaction/
  amount_keypad.dart  transaction_tile.dart  transaction_group_header.dart
  filter_bar.dart  refund_summary.dart  repayment_summary.dart
client/apps/ledger_app/lib/application/
  transaction/{transaction_usecases,transaction_providers}.dart
  transfer/transfer_usecases.dart
  refund/refund_usecases.dart
  repayment/repayment_usecases.dart
client/apps/ledger_app/test/
  transaction_flow_test.dart  transfer_flow_test.dart  refund_flow_test.dart
  repayment_flow_test.dart  delete_restore_test.dart  balance_consistency_test.dart
  outbox_coalesce_flow_test.dart
```

## 9. 验收标准

1. 五类记录均可在双端创建、查看、编辑、删除。
2. 转账后两账户余额正确，净资产不变（手续费除外）；`fee_minor` 与手续费交易金额一致。
3. 退款后原交易显示"已退款 X / Y"，再次超额退款被拒；退款计入自身月份。
4. 删除含退款的原交易被拒，提示明确。
5. 删除转账后其手续费交易同时消失。
6. **信用卡还款**：全额后 `balance=0`；部分后 `owed` 减少、`available_credit` 增加；超额后余额为正且显示"多还"；还款不出现在收入/支出统计中。
7. 日小计 = 当日收入 − 当日支出，与明细一致。
8. 筛选与搜索组合正确。
9. 软删除后列表消失、回收站可见、恢复后回原位；**删除→恢复不被折叠成永久删除**。
10. 1000 条数据首屏 ≤ 300ms，滚动 ≥ 55fps。
11. 每次写操作生成对应 Outbox（含转账的两条），`local_revision+1` 且 `version` 不变。
12. 修改记账日期后归属月份变化，但改设备时区不改变历史记录。

## 10. 测试要求

```bash
cd client && flutter analyze
cd client/apps/ledger_app && flutter test
cd client/apps/ledger_app && flutter test test/transaction_flow_test.dart
cd client/apps/ledger_app && flutter test test/transfer_flow_test.dart
cd client/apps/ledger_app && flutter test test/refund_flow_test.dart
cd client/apps/ledger_app && flutter test test/repayment_flow_test.dart
cd client/apps/ledger_app && flutter test test/balance_consistency_test.dart
cd client/apps/ledger_app && flutter test test/outbox_coalesce_flow_test.dart
```

必测：超额退款、删除保护、级联删除手续费、撤销删除、跨月边界记录归属月份、还款超额。

## 11. 人工确认事项

1. 转账手续费是否强制选择分类（默认"手续费"系统分类）。
2. 退款是否允许换账户（建议允许，UI 明示）。
3. 是否提供"批量编辑分类"（建议 P1）。
4. 还款页是否作为独立页面（当前 P10）还是账户详情内嵌（当前独立页面 + 入口）。

## 12. 失败处理要求

- 若 domain 缺少能力：**不得**在 UI 重写计算，回到 PHASE-08 补 API 并更新文档与夹具。
- 若列表性能不达标：检查索引与查询，必要时引入 keyset 分页。
- 若余额与 domain 不一致：立即定位（UI 计算 or 查询错误），不得用"四舍五入"解释。

## 13. 阶段完成条件

1. §9 全部满足。
2. 集成测试与性能数据已附。
3. 测试命令已实际运行，输出入交接单。
4. PHASE_STATUS 更新。

## 14. 下一阶段交接要求

- 交接单需提供：UseCase 清单、Outbox 生成与折叠规则、筛选参数、性能数据、还款实现说明。
- PHASE-12 使用交易数据做统计；PHASE-15 使用 outbox 做同步。
