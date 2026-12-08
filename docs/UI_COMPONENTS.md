# Ledger UI 组件规范（UI_COMPONENTS）

| 项目 | 内容 |
| --- | --- |
| 版本 | **v1.1（PHASE-00-R1 整改版）** |
| 位置 | 共享组件在 `client/packages/ledger_ui`；业务组件在 `client/apps/ledger_app/lib/presentation/widgets` |
| 关联 | UI_UX_SPEC v1.1（令牌与页面清单来源）、PRD v1.1 |
| 整改依据 | 审查 B-20（组件页面清单统一）、B-28（导航映射与页面清单一致） |

---

## 1. 组件分层

| 层 | 内容 | 依赖 |
| --- | --- | --- |
| L0 令牌 | ColorTokens、SpacingTokens、TypographyTokens、RadiusTokens（`ThemeExtension<LedgerTokens>`） | 无 |
| L1 原子 | AppButton、AppTextField、AppIconButton、MoneyText、StatusBadge、SectionCard、EmptyState、ErrorState、LoadingSkeleton | 令牌 |
| L2 复合 | AmountKeypad、AccountPickerTile、CategoryChip、TransactionTile、StatCard、BudgetProgressBar、FilterChipRow、DateRangePicker、**DeviceTile**、**ProgressBanner** | L1 |
| L3 业务 | TransactionForm、TransferForm、RefundForm、**RepaymentForm**、CategoryPickerSheet、ConflictDiffView、SyncStatusBanner、**MergeProgressView** | L2 + domain 视图模型 |

## 2. 组件清单

### L1 原子组件

| 组件 | 必需参数 | 行为 | 状态 |
| --- | --- | --- | --- |
| AppButton | `label, onPressed, variant(primary/secondary/ghost/danger), size` | 点击防抖 300ms；loading 时禁用 | default/hover/pressed/disabled/loading |
| AppTextField | `controller, label, validator, keyboardType` | 错误文本在下方，红色边框 | default/focused/error/disabled |
| AppIconButton | `icon, semanticLabel, onPressed` | 最小 44×44 触控区 | default/hover/pressed/disabled |
| MoneyText | `amountMinor, currencyScale, sign(always/auto), style` | 统一格式化；等宽数字 | 正/负/零/缩写 |
| StatusBadge | `label, tone(neutral/success/warning/danger)` | 圆角胶囊 | — |
| SectionCard | `title, child, action` | 描边 1px、圆角 12、内边距 16 | — |
| EmptyState | `icon, title, description, actionLabel` | 居中 + 行动按钮 | — |
| ErrorState | `message, onRetry` | 错误图标 + 重试 | — |
| LoadingSkeleton | `type(list/card/chart), count` | 呼吸动画 | — |

### L2 复合组件

| 组件 | 说明 | 关键约束 |
| --- | --- | --- |
| AmountKeypad | 0–9、小数点、退格、运算符、完成 | 整数最多 9 位、小数固定 2 位；内部整数累积，禁 `double` |
| AccountPickerTile | 账户图标、名称、余额 | 归档账户默认隐藏，可"显示归档"；**还款场景过滤掉信用卡/负债类** |
| CategoryChip | 图标、名称、选中态 | 最近使用置顶；一级/二级分组 |
| TransactionTile | 分类图标、备注/分类名、账户、日期、金额、待同步角标 | 日期显示 `occurred_local_date`；负数红 |
| StatCard | 标题、主数值、副数值、趋势箭头 | 数值走 MoneyText |
| BudgetProgressBar | 已用/总额、百分比、超支态 | >100% 红色并显示超出额 |
| FilterChipRow | 多选时间/账户/分类/类型 | 与列表查询联动，显示已选数量 |
| DateRangePicker | 快捷区间（本周/本月/上月/今年/自定义） | 周起始日读 `week_start` |
| **DeviceTile**（新） | 设备名、平台图标、版本、最后活跃（相对时间）、当前设备标记、操作（移除） | 移除需二次确认；当前设备允许移除但随后进入 `suspended` |
| **ProgressBanner**（新） | 顶部进度条 + 文案 + 取消 | 用于"合并本地数据"、"批量同步" |

### L3 业务组件

| 组件 | 说明 | 依赖 |
| --- | --- | --- |
| TransactionForm | 支出/收入表单 | AmountKeypad + 校验器 |
| TransferForm | 转账表单：转出/转入、金额、手续费、分类 | 账户选择器 |
| RefundForm | 退款表单：剩余可退、金额上限 | 原交易数据 |
| **RepaymentForm**（新） | 还款表单：信用卡摘要、还款账户、金额（默认 `owed`）、手续费、日期；超额警告条 | 账户数据 + `owed_minor` 派生值 |
| CategoryPickerSheet | 两级分类选择（Tab 收入/支出） | CategoriesProvider |
| ConflictDiffView | 左右对比本地/云端字段，高亮差异，F 级字段标红提示"需人工确认" | 冲突模型 |
| SyncStatusBanner | 顶部横幅：冲突/同步失败/离线/设备被移除 | SyncStateProvider |
| **MergeProgressView**（新） | 本地/云端记录数、进度、失败项列表与重试 | SyncEngine 合并状态 |

## 3. 导航映射（覆盖 UI_UX_SPEC §4 的全部 21 个页面）

| # | 页面 | Android 入口 | Windows 入口 | 阶段 |
| --- | --- | --- | --- | --- |
| P01 | 启动/引导 | 冷启动 | 冷启动 | 07 |
| P02 | 登录/注册 | 设置 → 账号与同步 | 设置 → 账号与同步 | 07/13 |
| P03 | 合并本地数据 | 登录成功后自动进入 | 同 | 07/13 |
| P04 | 首页 | 底部 Tab 1 | 侧栏 首页 | 12 |
| P05 | 账单列表 | 底部 Tab 2 | 侧栏 账单 | 11 |
| P06 | 账单详情 | 列表项点击 | 右详情面板 / 列表项点击 | 11 |
| P07 | 记账页 | 底部 FAB | 侧栏 记账按钮 / Ctrl+N | 11 |
| P08 | 转账页 | FAB 长按 → 转账 | 记账按钮下拉 → 转账 | 11 |
| P09 | 退款页 | 支出详情 → 退款 | 详情面板 → 退款 | 11 |
| P10 | 信用卡还款页 | 账户详情 → 还款 | 账户详情 → 还款 | 11 |
| P11 | 账户列表 | 首页"账户"卡片入口 | 侧栏 账户 | 10 |
| P12 | 账户详情 | 账户列表项点击 | 侧栏 账户 → 列表选中 | 10 |
| P13 | 账户编辑 | 账户详情 → 编辑 | 详情面板 → 编辑 | 10 |
| P14 | 分类管理 | 设置 → 分类 | 设置 → 分类 | 10 |
| P15 | 统计 | 底部 Tab 4 → 统计页签 | 侧栏 统计 | 12 |
| P16 | 预算 | 首页预算卡 / 底部 Tab 4 → 预算页签 | 侧栏 预算 | 12 |
| P17 | 设置 | 底部 Tab 5 | 侧栏 底部 设置 | 07 |
| P18 | 回收站 | 设置 → 回收站 | 设置 → 回收站 | 11 |
| P19 | 冲突解决中心 | 全局横幅 → 冲突中心 | 全局横幅 → 冲突中心 / 设置 → 冲突 | 15 |
| P20 | 设备管理 | 设置 → 账号与同步 → 设备管理 | 设置 → 账号与同步 → 设备管理 | 07/13 |
| P21 | 同步状态 | 设置 → 账号与同步 → 同步状态 | 同 | 15 |

> **一致性要求**：本表 21 行必须与 UI_UX_SPEC §4 的 21 行一一对应（编号、名称、阶段）。PHASE-05 验收时用脚本核对行数与编号。

## 4. 表格模式（Windows，P1）

| 功能 | 规范 |
| --- | --- |
| 列 | 日期（本地日期）、备注、分类、账户、金额、状态 |
| 排序 | 点击列头切换升/降序 |
| 行内编辑 | 双击备注可直接编辑 |
| 批量操作 | 勾选后批量删除/改分类 |
| 导出 | 当前筛选结果导出 CSV |

## 5. 主题与适配实现要求

1. 所有颜色来自 `ThemeExtension<LedgerTokens>`，禁止 `Color(0xFF...)` 硬编码。
2. 断点判断只允许出现在 `layout/adaptive_builder.dart`。
3. 组件不得直接调用 Repository；只接收数据与回调。
4. 所有文本走 `AppLocalizations`（MVP 仅中文，结构保留）。
5. 金额一律经 `MoneyText`，禁止组件内格式化。
6. 日期显示一律使用 `occurred_local_date`，禁止运行时把 `occurred_at` 按当前时区重算。

## 6. 测试要求（PHASE-07/12）

| 组件 | 测试 |
| --- | --- |
| MoneyText | 0 / 负数 / 超大 / 2 位小数 / 缩写 |
| AmountKeypad | 输入序列、上限、非法输入拦截 |
| BudgetProgressBar | 0% / 50% / 100% / 120% |
| TransactionTile | 收入 / 支出 / 退款 / 已删除 四态 |
| RepaymentForm | 全额 / 部分 / 超额警告 / 非法账户 |
| DeviceTile | 当前设备标记、移除二次确认 |
| EmptyState / ErrorState / LoadingSkeleton | golden |
| AdaptiveBuilder | compact/medium/expanded 快照 |

## 7. 待确认

- 是否采用 Material 3（建议是）。
- 是否使用自定义图标包（建议先用 Material Symbols）。
- 是否引入 golden test 基线图（建议引入）。