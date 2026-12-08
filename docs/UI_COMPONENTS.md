# Ledger UI 组件规范（UI_COMPONENTS）

| 项目 | 内容 |
| --- | --- |
| 版本 | v1.0（初稿，待 PHASE-05/07 评审） |
| 位置 | 共享组件放在 packages/ledger_ui；业务组件放在 apps/ledger_app/lib/presentation/widgets |
| 关联 | UI_UX_SPEC（令牌来源） |

---

## 1. 组件分层

| 层 | 内容 | 依赖 |
| --- | --- | --- |
| L0 令牌 | ColorTokens、SpacingTokens、TypographyTokens、RadiusTokens | 无 |
| L1 原子 | AppButton、AppTextField、AppIconButton、MoneyText、StatusBadge、SectionCard、EmptyState、ErrorState、LoadingSkeleton | 令牌 |
| L2 复合 | AmountKeypad、AccountPickerTile、CategoryChip、TransactionTile、StatCard、BudgetProgressBar、FilterChipRow、DateRangePicker | L1 |
| L3 业务 | TransactionForm、TransferForm、RefundForm、CategoryPickerSheet、ConflictDiffView、SyncStatusBanner | L2 + domain 视图模型 |

## 2. 组件清单

### L1 原子组件

| 组件 | 必需参数 | 行为 | 状态 |
| --- | --- | --- | --- |
| AppButton | label, onPressed, variant(primary/secondary/ghost/danger), size | 点击防抖 300ms；loading 时禁用 | default/hover/pressed/disabled/loading |
| AppTextField | controller, label, validator, keyboardType | 错误文本在下方显示，红色边框 | default/focused/error/disabled |
| AppIconButton | icon, semanticLabel, onPressed | 最小 44x44 触控区 | default/hover/pressed/disabled |
| MoneyText | amountMinor, currencyScale, sign(always/auto), style | 统一格式化；等宽数字 | 正/负/零/缩写 |
| StatusBadge | label, tone(neutral/success/warning/danger) | 圆角胶囊 | — |
| SectionCard | title, child, action | 卡片描边 1px，圆角 12，内边距 16 | — |
| EmptyState | icon, title, description, actionLabel | 居中布局，行动按钮 | — |
| ErrorState | message, onRetry | 错误图标 + 重试 | — |
| LoadingSkeleton | type(list/card/chart), count | 呼吸动画 | — |

### L2 复合组件

| 组件 | 说明 | 关键约束 |
| --- | --- | --- |
| AmountKeypad | 0-9、小数点、退格、运算符(+ -)、完成 | 整数最多 9 位，小数固定 2 位；不使用 `double`，内部累积为整数 |
| AccountPickerTile | 账户图标、名称、余额 | 归档账户默认隐藏，可"显示归档" |
| CategoryChip | 图标、名称、选中态 | 最近使用置顶；一级/二级分组 |
| TransactionTile | 分类图标、备注/分类名、账户、时间、金额、待同步角标 | 金额右对齐；负数红 |
| StatCard | 标题、主数值、副数值、趋势箭头 | 数值走 MoneyText |
| BudgetProgressBar | 已用/总额、百分比、超支态 | 超过 100% 时红色 + 显示超出额 |
| FilterChipRow | 可多选时间/账户/分类/类型 | 与列表查询联动，显示已选数量 |
| DateRangePicker | 快捷区间（本周/本月/上月/今年/自定义） | 时区按用户设置 |

### L3 业务组件

| 组件 | 说明 | 依赖 |
| --- | --- | --- |
| TransactionForm | 支出/收入表单：金额键盘、账户、分类、时间、备注 | AmountKeypad + 校验器 |
| TransferForm | 转账表单：转出/转入账户、金额、手续费、分类 | 账户选择器 |
| RefundForm | 退款表单：展示剩余可退，金额上限 | 原交易数据 |
| CategoryPickerSheet | 两级分类选择（Tab 收入/支出） | CategoriesProvider |
| ConflictDiffView | 左右对比本地/云端字段，高亮差异 | 冲突模型 |
| SyncStatusBanner | 顶部横幅：有冲突/同步失败/离线 | SyncStateProvider |

## 3. 导航映射

| 功能 | Android 入口 | Windows 入口 |
| --- | --- | --- |
| 首页 | 底部 Tab 1 | 侧栏 首页 |
| 账单 | 底部 Tab 2 | 侧栏 账单 |
| 记一笔 | 底部 FAB | 侧栏 记账按钮 + Ctrl+N |
| 账户 | 首页"账户"卡片入口 / 设置 | 侧栏 账户 |
| 统计 | 底部 Tab 4 | 侧栏 统计 |
| 预算 | 首页预算卡入口 / 统计页 Tab | 侧栏 预算 |
| 设置 | 底部 Tab 5 | 侧栏 底部 设置 |
| 分类管理 | 设置 -> 分类 | 设置 -> 分类 |
| 回收站 | 设置 -> 回收站 | 设置 -> 回收站 |
| 冲突中心 | 全局横幅 -> 冲突中心 | 全局横幅 -> 冲突中心 |

## 4. 表格模式（Windows，P1）

| 功能 | 规范 |
| --- | --- |
| 列 | 日期、备注、分类、账户、金额、状态 |
| 排序 | 点击列头切换升降序 |
| 行内编辑 | 双击备注可直接编辑 |
| 批量操作 | 勾选后批量删除/改分类 |
| 导出 | 当前筛选结果导出 CSV |

## 5. 主题与适配实现要求

1. 所有颜色必须来自 `ThemeExtension<LedgerTokens>`，禁止在 widget 内写 `Color(0xFF...)`。
2. 断点判断只允许出现在 `layout/adaptive_builder.dart` 一处。
3. 组件不得直接调用 Repository；只接收数据与回调。
4. 所有文本必须走 `AppLocalizations`（MVP 仅中文，但结构保留）。

## 6. 测试要求（PHASE-07/12）

| 组件 | 测试 |
| --- | --- |
| MoneyText | 格式化边界（0、负数、超大、2 位小数） |
| AmountKeypad | 输入序列、上限、非法输入拦截 |
| BudgetProgressBar | 0%、50%、100%、120% 渲染 |
| TransactionTile | 收入/支出/退款三种显示 |
| EmptyState / ErrorState / LoadingSkeleton | golden test |
| AdaptiveBuilder | 三个断点快照测试 |

## 7. 待确认

- 是否采用 Material 3（建议是，Flutter 默认支持）。
- 是否使用自定义图标包（建议先用 Material Symbols）。
- 是否引入 golden test 基线图（建议引入，成本低）。