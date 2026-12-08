# PHASE-05 UI/UX 设计

| 字段 | 内容 |
| --- | --- |
| 阶段编号 | PHASE-05 |
| 阶段名称 | UI/UX 设计与组件规范 |
| 阶段类型 | 文档 |
| 前置依赖 | PHASE-01、PHASE-02 COMPLETED |
| 当前状态 | NOT_STARTED |

---

## 0. 开卷确认（AGENTS.md §0 强制）

| # | 动作 | 完成 |
| --- | --- | --- |
| 1 | 完整阅读 `AGENTS.md` | [ ] |
| 2 | 阅读 `management/PHASE_STATUS.md`（确认 01、02 为 COMPLETED） | [ ] |
| 3 | 阅读 `management/PHASE_DEPENDENCIES.md` | [ ] |
| 4 | 阅读本提示词 §3 全部"必读文档" | [ ] |
| 5 | 阅读 `docs/ARCHITECTURE.md` §6（本阶段不涉及代码，标注 N/A） | [ ] |
| 6 | 填写 `management/HANDOFF_TEMPLATE.md` 第 0 节 | [ ] |

## 1. 阶段目标

1. 把 `docs/UI_UX_SPEC.md` 与 `docs/UI_COMPONENTS.md` 评审为可施工的设计基线。
2. 让 PHASE-07（外壳）与 PHASE-10/11/12（业务页面）能直接按规范实现，无需二次设计。
3. 固化设计令牌、组件契约、四态（加载/空/错误/正常）、双端适配规则、**21 页页面清单**。

## 2. 前置依赖

- PHASE-01 `COMPLETED`（需求冻结）。
- PHASE-02 `COMPLETED`（模块边界；UI 包归属确定）。

## 3. 必读文档

| 文档 | 关注章节 |
| --- | --- |
| `AGENTS.md` | §0、§3 A-08、§11 文档更新规范 |
| `management/PHASE_STATUS.md` / `management/PHASE_DEPENDENCIES.md` / `management/DECISION_LOG.md` | 全文（DL-07 设置项阶段归属、DL-08 设备管理归属） |
| `docs/UI_UX_SPEC.md` | 全文（§4 页面清单 21 页） |
| `docs/UI_COMPONENTS.md` | 全文（§3 导航映射 21 行） |
| `docs/PRD.md` | §4 用户流程、§5 异常场景、FR-13 还款、FR-10-8 设备管理 |
| `docs/PROJECT_PLAN.md` | §14 UI 页面分配 |
| `docs/ARCHITECTURE.md` | §3 客户端结构、§3.5 路由 |
| `docs/GLOSSARY.md` | 术语（UI 文案用词） |

## 4. 详细执行任务

| 序号 | 任务 | 要点 |
| --- | --- | --- |
| T-05-1 | 绘制双端导航图（Android 底部 5 项 / Windows 侧栏），标注每页入口 | 与 UI_COMPONENTS §3 的 21 行一一对应 |
| T-05-2 | 逐页定义布局结构（区域划分、层级、滚动行为） | **21 页全覆蓋**（P01~P21） |
| T-05-3 | 定义每页四态（加载/空/错误/正常）与具体文案 | 文案使用 GLOSSARY 术语 |
| T-05-4 | 定义设计令牌最终值（颜色/间距/圆角/字体/阴影），输出 Dart 常量草案（仅文档内） | 明暗双主题 |
| T-05-5 | 定义记账流程交互细节（金额键盘、默认值、保存反馈） | ≤5 秒完成一笔 |
| T-05-6 | 定义图表规范（fl_chart）：轴、颜色、空数据、点击、性能 | 不做过度动画 |
| T-05-7 | 定义 Windows 快捷键与焦点顺序 | 含**单实例**行为 |
| T-05-8 | 定义可访问性要求（语义标签、对比度、字号缩放） | 同 SPEC §9 |
| T-05-9 | 定义窗口尺寸与断点适配矩阵 | 960×640 最小 |
| T-05-10 | 输出 Golden Test 基线清单 | UI_COMPONENTS §6 |
| T-05-11 | 提供 Figma 交付清单；Figma 未就绪则登记待办 | OPEN_QUESTIONS |
| T-05-12 | 复核文案（错误提示、危险操作确认、离线提示、**设备被移除**、**导出隐私风险**、**时区变更**、**DST 顺延**） | SPEC §8 |
| T-05-13 | 明确设置项阶段归属：货币符号（07）、周起始日（12）、同步开关（15）、清除数据（16） | DL-07 |
| T-05-14 | 明确**设置中无"服务器地址"入口**（E-05） | SPEC §2 |
| T-05-15 | 页面数量口径统一为 **21 页 / 9 个核心页**，与 PROJECT_PLAN §14 一致 | 全文档 |

## 5. 允许修改范围

- `docs/UI_UX_SPEC.md`、`docs/UI_COMPONENTS.md`、`docs/OPEN_QUESTIONS.md`、`docs/GLOSSARY.md`（新增 UI 术语）。
- `management/*`。
- 可选新增 `docs/FIGMA_HANDOFF.md`。

## 6. 禁止修改范围

- 不得编写 Flutter 代码或组件实现（PHASE-07 起）。
- 不得修改 PRD 需求与账务规则。
- 不得引入新的状态管理或图表库。
- 不得改变已确定的 21 页清单（增删页面须走 PRD 修订）。

## 7. 技术约束

1. 所有颜色必须来自 `ThemeExtension<LedgerTokens>`，文档中给出常量名。
2. 断点判断只允许在 `AdaptiveBuilder` 一处。
3. 组件不得直接访问 Repository。
4. 图表数据来自视图模型，不在 widget 内计算。
5. 金额展示必须走统一 `MoneyText`；日期展示必须用 `occurred_local_date`。
6. 双端共用同一信息架构，仅布局与入口不同。

## 8. 预期交付文件

- `docs/UI_UX_SPEC.md`（v1.2 冻结）
- `docs/UI_COMPONENTS.md`（v1.2 冻结）
- `docs/FIGMA_HANDOFF.md`（可选）
- `docs/OPEN_QUESTIONS.md`（Figma 链接、平板支持）
- `management/PHASE_STATUS.md`、`management/CHANGELOG.md`、`management/HANDOFF_TEMPLATE.md`

## 9. 验收标准

1. 全部页面（**21 个**，P01~P21）都有布局描述与四态定义。
2. 设计令牌完整（颜色 ≥ 10、间距 ≥ 5、圆角 ≥ 3、字体 ≥ 4）。
3. 组件清单分 L0–L3 四层，每个组件有必需参数与状态说明；新增组件（DeviceTile、RepaymentForm、MergeProgressView、ProgressBanner）已登记。
4. 记账流程从点击"+"到保存返回，步骤数 ≤ 4。
5. 双端导航映射表完整（21 行，功能 × Android 入口 × Windows 入口 × 阶段）。
6. Golden Test 基线清单明确。
7. 空态/错误态文案齐全且符合 §8 文案规范。
8. **页面数量在 UI_UX_SPEC §4、UI_COMPONENTS §3、PROJECT_PLAN §14、prompts/07 四处一致（脚本校验行数与编号）**。

## 10. 测试要求

| 检查 | 方法 |
| --- | --- |
| 页面覆盖 | 比对 PRD 页面清单与 SPEC 页面表（差集为空） |
| 页面数量一致 | `scripts/check_consistency.ps1` 校验 `P\d\d` 行数 = 21（两文件） |
| 四态完整 | 脚本检查每页是否含"加载/空/错误"关键词 |
| 令牌唯一 | 检查颜色值无重复定义冲突 |
| 断点一致 | 断点值与 ARCHITECTURE §3 一致 |
| 设置项归属 | 核对 DL-07 的四项阶段标注存在 |

## 11. 人工确认事项

1. 视觉方向确认（配色、字体）。
2. Figma 是否作为准绳（当前文档为主要准绳）。
3. 是否支持平板（P1 决定）。
4. 21 页清单是否完整（尤其设备管理与还款页）。

## 12. 失败处理要求

- 若 Figma 缺失：以文档为准，记录待补，不得因缺稿阻塞。
- 若某页面需求无法在规范内表达：登记 OPEN_QUESTIONS，评估是否拆分页面。
- 若发现页面数量不一致：以本阶段清单为准，修正其他文档并记录。

## 13. 阶段完成条件

1. §9 全部满足。
2. 两份文档标记 `Frozen v1.2`。
3. 测试命令已运行，输出入交接单。
4. 人工确认视觉方向。

## 14. 下一阶段交接要求

- 交接单需提供：21 页页面清单、组件清单、令牌常量表、Golden 清单。
- PHASE-07 直接按令牌与导航图实现外壳（含设备管理页壳）。
