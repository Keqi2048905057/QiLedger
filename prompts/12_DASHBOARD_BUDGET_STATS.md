# PHASE-12 首页、预算与统计

| 字段 | 内容 |
| --- | --- |
| 阶段编号 | PHASE-12 |
| 阶段名称 | 首页概览、预算与统计报表 |
| 阶段类型 | 代码 |
| 前置依赖 | PHASE-11 COMPLETED |
| 当前状态 | NOT_STARTED |

---

## 0. 开卷确认（AGENTS.md §0 强制）

| # | 动作 | 完成 |
| --- | --- | --- |
| 1 | 完整阅读 `AGENTS.md` | [ ] |
| 2 | 阅读 `management/PHASE_STATUS.md`（确认 PHASE-11 为 COMPLETED） | [ ] |
| 3 | 阅读 `management/PHASE_DEPENDENCIES.md` | [ ] |
| 4 | 阅读本提示词 §3 全部"必读文档" | [ ] |
| 5 | 阅读 `docs/ARCHITECTURE.md` §6 依赖矩阵 | [ ] |
| 6 | 填写 `management/HANDOFF_TEMPLATE.md` 第 0 节 | [ ] |

## 1. 阶段目标

1. 实现首页 Dashboard（本月收支/结余/净资产、趋势、分类占比、预算进度、最近 5 笔）。
2. 实现预算模块（总预算 + 分类预算、进度、超支提示）。
3. 实现统计报表（时间维度切换、分类排行、账户维度、环比/同比、**周起始日设置**）。

## 2. 前置依赖

- PHASE-11 `COMPLETED`（五类交易数据与查询可用）。

## 3. 必读文档

| 文档 | 关注章节 |
| --- | --- |
| `AGENTS.md` | §0、§7 账务规范、§11 文档更新规范 |
| `management/PHASE_STATUS.md` / `management/PHASE_DEPENDENCIES.md` / `management/DECISION_LOG.md` | 全文（DL-07 周起始日归属 PHASE-12） |
| `docs/PRD.md` | FR-07/08/09、FR-12-3 周起始日 |
| `docs/ACCOUNTING_RULES.md` | §0 INV-08、§7 统计口径、§7.3 退款月份、§9.3 周起始日 |
| `docs/UI_UX_SPEC.md` | P04 首页、P15 统计、P16 预算 |
| `docs/UI_COMPONENTS.md` | StatCard、BudgetProgressBar、图表组件 |
| `docs/TEST_PLAN.md` | §9.3 性能门槛 |

## 4. 详细执行任务

| 序号 | 任务 | 要点 |
| --- | --- | --- |
| T-12-1 | 实现首页四张数字卡片（收入/支出/结余/净资产） | 数值来自 domain（INV-08） |
| T-12-2 | 实现近 7/30 天趋势图（fl_chart 折线或柱状） | 空数据友好 |
| T-12-3 | 实现分类占比饼图（Top 6 + 其他，点击跳转筛选） | 退款按自身分类 |
| T-12-4 | 实现预算进度卡（含超支态） | — |
| T-12-5 | 实现最近 5 笔交易列表 | — |
| T-12-6 | 实现预算列表页与预算编辑（总额/分类） | 唯一约束校验 |
| T-12-7 | 实现预算进度计算（含分类子树聚合、退款冲减） | `BudgetCalculator` |
| T-12-8 | 实现统计页：时间维度切换（日/周/月/年/自定义） | **周起始日读 `app_settings.week_start`（DL-07）** |
| T-12-9 | 实现分类排行列表（Top N + 其他） | — |
| T-12-10 | 实现账户维度统计（各账户收支与余额变化） | 与账户详情一致 |
| T-12-11 | 实现环比/同比（基数 0 显示 "—"） | 避免除零 |
| T-12-12 | 实现设置页"周起始日"选项 | 切换后统计即时重算 |
| T-12-13 | 实现统计查询性能优化（聚合 SQL + 索引） | ≤ 200ms |
| T-12-14 | 实现首页/统计 Provider 缓存与刷新策略 | 写入后失效 |
| T-12-15 | 编写组件与集成测试 + 性能基准 | — |
| T-12-16 | 更新台账 | `management/*` |

## 5. 允许修改范围

- `client/apps/ledger_app/lib/presentation/pages/{dashboard,budget,stats}/**`。
- `client/apps/ledger_app/lib/presentation/widgets/{chart,stat,budget}/**`。
- `client/apps/ledger_app/lib/application/{dashboard,budget,stats}/**`。
- `client/packages/ledger_domain`（仅新增统计函数，需同步 ACCOUNTING_RULES 与共享夹具）。
- `client/apps/ledger_app/test/**`。

## 6. 禁止修改范围

- 不得修改交易/账户/分类的写入逻辑。
- 不得实现同步（PHASE-15）。
- 不得引入除 fl_chart 外的图表库。
- 不得在 widget 内做统计计算（必须走 domain / 聚合查询）。
- 不得用运行时 `DateTime` 时区换算代替 `occurred_local_date` 分组。

## 7. 技术约束

1. 统计口径严格按 ACCOUNTING_RULES §7。
2. 图表数据量：趋势图最多 366 个点，超出按粒度聚合。
3. 月/周边界按本地日期锚点 + `week_start` 计算，**不**做时区换算。
4. 首页加载不阻塞首帧（骨架屏 → 数据）。
5. 计算用整数，展示才转 double。

## 8. 预期交付文件

```
client/apps/ledger_app/lib/presentation/pages/
  dashboard/dashboard_page.dart
  budget/{budget_page,budget_edit_page}.dart
  stats/stats_page.dart
client/apps/ledger_app/lib/presentation/widgets/
  chart/{trend_chart,category_pie_chart}.dart
  stat/{stat_card,ranking_list}.dart
  budget/{budget_progress_card,budget_progress_bar}.dart
client/apps/ledger_app/lib/application/
  dashboard/dashboard_providers.dart
  budget/budget_usecases.dart
  stats/stats_providers.dart
client/apps/ledger_app/test/
  dashboard_test.dart  budget_test.dart  stats_test.dart  weekly_start_test.dart
  chart_golden_test.dart  performance_dashboard_test.dart
```

## 9. 验收标准

1. 首页 4 个数字与明细累加完全一致（自动化断言）。
2. **净资产符合 INV-08**（负债正余额计入、`include_in_net_worth=false` 排除）。
3. 趋势图、饼图空数据时显示空态而非崩溃。
4. 饼图点击后跳转带筛选的列表，结果与扇区数值一致。
5. 预算：设置 3000，已用 3200 → 显示超支，超出 200。
6. 分类预算子树聚合正确。
7. 退款后预算"已用"减少。
8. 统计切换日/周/月/年后数据正确；**修改周起始日后周分组随之变化**。
9. 环比基数为 0 时显示 "—"。
10. 首页冷启动到内容可见 ≤ 3s（Windows）/ ≤ 2.5s（Android）。
11. 统计查询 1 万条数据 ≤ 200ms。

## 10. 测试要求

```bash
cd client && flutter analyze
cd client/apps/ledger_app && flutter test
cd client/apps/ledger_app && flutter test test/dashboard_test.dart test/budget_test.dart test/stats_test.dart
cd client/apps/ledger_app && flutter test test/weekly_start_test.dart
cd client/apps/ledger_app && flutter test test/chart_golden_test.dart
cd client/apps/ledger_app && flutter test test/performance_dashboard_test.dart
```

## 11. 人工确认事项

1. 首页卡片布局（4 卡 vs 2×2）。
2. 预算是否支持"跨月结转"（建议 P2）。
3. 饼图聚合规则（Top 6 + 其他）。
4. 周起始日默认值（周一）。

## 12. 失败处理要求

- 若统计口径与 domain 不一致：以 ACCOUNTING_RULES 为准修正。
- 若图表性能差：降低动画与数据点，不得牺牲准确性。
- 若出现除零/负数百分比：修正为安全计算并补测试。

## 13. 阶段完成条件

1. §9 全部满足。
2. 性能基准数据已附。
3. 测试命令已实际运行，输出入交接单。
4. PHASE_STATUS 更新。

## 14. 下一阶段交接要求

- 交接单需提供：统计函数清单、查询与索引对应关系、性能数据、周起始日实现说明。
- PHASE-15 需确保首页数据在同步后刷新；PHASE-17 用这些数据做 G 系列验收。
