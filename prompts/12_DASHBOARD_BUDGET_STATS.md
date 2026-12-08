# PHASE-12 首页、预算与统计

| 字段 | 内容 |
| --- | --- |
| 阶段编号 | PHASE-12 |
| 阶段名称 | 首页概览、预算与统计报表 |
| 阶段类型 | 代码 |
| 前置依赖 | PHASE-11 COMPLETED |

---

## 1. 阶段目标

1. 实现首页 Dashboard（本月收支/结余/净资产、趋势、分类占比、预算进度、最近 5 笔）。
2. 实现预算模块（总预算 + 分类预算、进度、超支提示）。
3. 实现统计报表（时间维度切换、分类排行、账户维度、环比/同比）。

## 2. 前置依赖

- PHASE-11 `COMPLETED`（交易数据与查询可用）。

## 3. 必读文档

- `docs/PRD.md` FR-07/08/09。
- `docs/ACCOUNTING_RULES.md` §7 统计口径、§5 R-TR-05。
- `docs/UI_UX_SPEC.md` §5 令牌、§2 首页结构。
- `docs/UI_COMPONENTS.md` StatCard、BudgetProgressBar、图表规范。
- `docs/TEST_PLAN.md` §9.3 性能门槛。

## 4. 详细执行任务

| 序号 | 任务 | 要点 |
| --- | --- | --- |
| T-12-1 | 实现首页四张数字卡片（收入/支出/结余/净资产） | 数值来自 domain |
| T-12-2 | 实现近 7/30 天趋势图（fl_chart 折线或柱状） | 空数据友好 |
| T-12-3 | 实现分类占比饼图（Top 6 + 其他，点击跳转筛选） | |
| T-12-4 | 实现预算进度卡（含超支态） | |
| T-12-5 | 实现最近 5 笔交易列表 | |
| T-12-6 | 实现预算列表页与预算编辑（总额/分类） | 唯一约束校验 |
| T-12-7 | 实现预算进度计算（含分类子树聚合、退款冲减） | BudgetCalculator |
| T-12-8 | 实现统计页：时间维度切换（日/周/月/年/自定义） | 周起始日跟随设置 |
| T-12-9 | 实现分类排行列表（Top N + 其他） | |
| T-12-10 | 实现账户维度统计（各账户收支与余额变化） | |
| T-12-11 | 实现环比/同比（基数 0 显示"—"） | 避免除零 |
| T-12-12 | 实现统计查询的性能优化（聚合 SQL + 索引） | ≤ 200ms |
| T-12-13 | 实现首页/统计的 Provider 缓存与刷新策略 | 写入后失效 |
| T-12-14 | 编写组件与集成测试 + 性能基准 | |

## 5. 允许修改范围

- `lib/presentation/pages/dashboard/**`、`budget/**`、`stats/**`。
- `lib/presentation/widgets/chart/**`、`stat/**`、`budget/**`。
- `lib/application/dashboard/**`、`budget/**`、`stats/**`。
- `client/packages/ledger_domain`（仅新增统计函数，需同步 ACCOUNTING_RULES）。

## 6. 禁止修改范围

- 不得修改交易/账户/分类的写入逻辑。
- 不得实现同步（PHASE-15）。
- 不得引入除 fl_chart 外的图表库。
- 不得在 widget 内做统计计算（必须走 domain / 聚合查询）。

## 7. 技术约束

1. 统计口径严格按 ACCOUNTING_RULES §7。
2. 图表数据量：趋势图最多 366 个点，超出按粒度聚合。
3. 月份边界按用户时区计算。
4. 首页加载不阻塞首帧（骨架屏 → 数据）。
5. 拒绝浮点精度问题：计算用整数，展示才转 double。

## 8. 预期交付文件

```
lib/presentation/pages/
  dashboard/dashboard_page.dart
  budget/{budget_page,budget_edit_page}.dart
  stats/stats_page.dart
lib/presentation/widgets/
  chart/{trend_chart,category_pie_chart}.dart
  stat/{stat_card,ranking_list}.dart
  budget/{budget_progress_card,budget_progress_bar}.dart
lib/application/
  dashboard/dashboard_providers.dart
  budget/budget_usecases.dart
  stats/stats_providers.dart
test/
  dashboard_test.dart  budget_test.dart  stats_test.dart  chart_golden_test.dart
```

## 9. 验收标准

1. 首页 4 个数字与明细累加完全一致（自动化断言）。
2. 趋势图、饼图空数据时显示空态而非崩溃。
3. 饼图点击后跳转到带筛选的账单列表，且结果与扇区数值一致。
4. 预算：设置总额 3000，已用 3200 → 显示超支，超出金额 200。
5. 分类预算子树聚合正确（子分类支出计入父预算）。
6. 退款后预算"已用"减少。
7. 统计切换日/周/月/年后数据正确；自定义区间含边界日。
8. 环比基数为 0 时显示"—"。
9. 首页冷启动到内容可见 ≤ 3s（Windows）/ ≤ 2.5s（Android）。
10. 统计查询 1 万条数据 ≤ 200ms。

## 10. 测试要求

```bash
flutter analyze
flutter test test/dashboard_test.dart test/budget_test.dart test/stats_test.dart
flutter test test/chart_golden_test.dart
# 性能
flutter test test/performance_dashboard_test.dart
```

## 11. 人工确认事项

1. 首页卡片布局（4 卡 vs 2x2）。
2. 预算是否支持"跨月结转"（建议 P2）。
3. 饼图分类聚合规则（Top 6 + 其他）。

## 12. 失败处理要求

- 若统计口径与 domain 不一致：以 ACCOUNTING_RULES 为准修正。
- 若图表性能差：降低动画与数据点，不得牺牲准确性。
- 若出现除零/负数百分比：修正为安全计算并补测试。

## 13. 阶段完成条件

1. 第 9 节全部满足。
2. 性能基准数据已附。
3. PHASE_STATUS 更新。

## 14. 下一阶段交接要求

- 交接单需提供：统计函数清单、查询与索引对应关系、性能数据。
- PHASE-15 需确保首页数据在同步后刷新；PHASE-17 用这些数据做 G 系列验收。