# PHASE-10 账户与分类

| 字段 | 内容 |
| --- | --- |
| 阶段编号 | PHASE-10 |
| 阶段名称 | 账户与分类（CRUD 全链路） |
| 阶段类型 | 代码 |
| 前置依赖 | PHASE-07、PHASE-08、PHASE-09 COMPLETED |
| 当前状态 | NOT_STARTED |

---

## 0. 开卷确认（AGENTS.md §0 强制）

| # | 动作 | 完成 |
| --- | --- | --- |
| 1 | 完整阅读 `AGENTS.md` | [ ] |
| 2 | 阅读 `management/PHASE_STATUS.md`（确认 07、08、09 为 COMPLETED） | [ ] |
| 3 | 阅读 `management/PHASE_DEPENDENCIES.md` | [ ] |
| 4 | 阅读本提示词 §3 全部"必读文档" | [ ] |
| 5 | 阅读 `docs/ARCHITECTURE.md` §6 依赖矩阵 | [ ] |
| 6 | 填写 `management/HANDOFF_TEMPLATE.md` 第 0 节 | [ ] |

## 1. 阶段目标

1. 实现账户与分类的完整业务闭环：列表、详情、创建、编辑、归档/隐藏、删除（软删除）、排序。
2. 打通 UI → UseCase → Repository → 本地库 → 领域校验 的完整链路。
3. 为 PHASE-11 提供账户/分类选择器与余额展示能力。

## 2. 前置依赖

- PHASE-07 `COMPLETED`（外壳与占位页 P11–P14）。
- PHASE-08 `COMPLETED`（校验器与余额计算）。
- PHASE-09 `COMPLETED`（Repository 与 DAO）。

## 3. 必读文档

| 文档 | 关注章节 |
| --- | --- |
| `AGENTS.md` | §0、§3 架构原则、§7 账务规范 |
| `management/PHASE_STATUS.md` / `management/PHASE_DEPENDENCIES.md` | 全文 |
| `docs/PRD.md` | FR-01、FR-02 |
| `docs/ACCOUNTING_RULES.md` | §2 账户类型与符号、§0 INV-08、§6 余额 |
| `docs/DATABASE.md` | §3.4、§3.5、§4.1、§4.2 |
| `docs/UI_UX_SPEC.md` | P11 账户列表、P12 账户详情、P13 账户编辑、P14 分类管理 |
| `docs/UI_COMPONENTS.md` | L2 组件（AccountPickerTile、CategoryChip） |
| `docs/SYNC_PROTOCOL.md` | §3.2 入队规则（写操作必产生 Outbox） |

## 4. 详细执行任务

| 序号 | 任务 | 要点 |
| --- | --- | --- |
| T-10-1 | 实现账户列表页（按类型分组、余额、归档开关） | 空态引导创建 |
| T-10-2 | 实现账户详情页（余额大字、**应还/可用额度**、本月收支、最近 20 笔、操作） | 数据来自 domain |
| T-10-3 | 实现账户编辑表单（类型、期初余额、图标、颜色、信用卡字段） | 类型创建后不可改 |
| T-10-4 | 实现信用卡字段联动（额度/账单日/还款日必填规则） | 1..28 校验 |
| T-10-5 | 实现分类管理页（两级树、系统分类隐藏、排序） | 拖拽或上下移 |
| T-10-6 | 实现分类编辑表单（名称/类型/父级/图标/颜色） | 两级限制 |
| T-10-7 | 实现账户/分类 UseCase（创建/更新/归档/软删除/排序） | 写操作走 UoW（含 Outbox） |
| T-10-8 | 实现系统预设分类种子（幂等，首次启动写入） | 不可重复插入 |
| T-10-9 | 实现账户/分类选择器组件（供 PHASE-11/13 复用） | 最近使用置顶；**还款场景过滤负债类** |
| T-10-10 | 实现删除保护：账户被引用时提示归档；分类被引用时软删除 | 提示文案 |
| T-10-11 | 实现"隐藏归档账户"开关（影响列表与选择器） | 默认隐藏 |
| T-10-12 | 实现 `include_in_net_worth` 开关并在详情展示提示 | INV-08 |
| T-10-13 | 编写 widget/集成测试 | 见测试要求 |
| T-10-14 | 更新台账 | `management/*` |

## 5. 允许修改范围

- `client/apps/ledger_app/lib/presentation/pages/{accounts,categories}/**`、`widgets/{account,category}/**`。
- `client/apps/ledger_app/lib/application/{account,category}/**`。
- `client/apps/ledger_app/lib/data/seed/**`。
- `client/packages/ledger_domain`（仅新增校验规则，需同步文档与夹具）。
- `client/apps/ledger_app/test/**`。

## 6. 禁止修改范围

- 不得实现交易/转账/退款/还款/预算/统计（PHASE-11/12）。
- 不得修改外壳导航结构（PHASE-07）。
- 不得修改数据库 Schema。
- 不得在 widget 内直接访问 DAO。
- 不得在 UI 层累加余额。

## 7. 技术约束

1. 所有写操作通过 UseCase + UoW，自动写入 Outbox。
2. 余额必须由 domain 计算。
3. 账户类型创建后不可修改（表单禁用）。
4. 分类两级限制在 UI + domain 双重校验。
5. 金额输入走统一 `AmountKeypad`；展示走 `MoneyText`。
6. 名称长度 ≤ 64，去首尾空格。
7. 软删除唯一约束：删除后同名可重建。

## 8. 预期交付文件

```
client/apps/ledger_app/lib/
  presentation/pages/accounts/{account_list_page,account_detail_page,account_edit_page}.dart
  presentation/pages/categories/{category_list_page,category_edit_page}.dart
  presentation/widgets/account/{account_picker_tile,account_form}.dart
  presentation/widgets/category/{category_chip,category_picker_sheet,category_form}.dart
  application/account/{account_usecases,account_providers}.dart
  application/category/{category_usecases,category_providers}.dart
  data/seed/default_categories.dart
client/apps/ledger_app/test/
  account_flow_test.dart  category_flow_test.dart  seed_idempotent_test.dart
  net_worth_toggle_test.dart
```

## 9. 验收标准

1. 双端可创建 6 种类型账户并正确显示余额。
2. 信用卡账户显示应还金额与可用额度，数值符合 ACCOUNTING_RULES §0/§2。
3. 创建同名账户被拒并给出明确提示；软删除后可重建同名。
4. 分类：创建二级正确、尝试创建三级被拒、删除后历史仍可查。
5. 系统预设分类只插入一次（重复初始化测试）。
6. 排序变更后重启保持。
7. 归档账户默认不在选择器出现，可切换显示。
8. **`include_in_net_worth=false` 的账户不计入净资产，但计入收支统计**（专项断言）。
9. 所有写操作产生 Outbox 记录（可查询验证），且 `local_revision+1`、`version` 不变。
10. 无任何 UI 层余额累加（代码审查 + 依赖检查）。

## 10. 测试要求

```bash
cd client && flutter analyze
cd client/apps/ledger_app && flutter test
cd client/apps/ledger_app && flutter test test/account_flow_test.dart test/category_flow_test.dart
cd client/apps/ledger_app && flutter test test/net_worth_toggle_test.dart
```

关键用例：创建/编辑/归档/删除/恢复、唯一冲突、种子幂等、Outbox 生成、版本语义。

## 11. 人工确认事项

1. 系统预设分类清单（建议 15–20 个一级 + 常用二级）。
2. 账户类型是否增加"其他资产"。
3. 归档账户是否影响净资产（当前：仍计入，除非 `include_in_net_worth=false`）。

## 12. 失败处理要求

- 若 Repository 缺少方法：在 `ledger_data` 中补充最小扩展，并更新交接单。
- 若 UI 与 domain 校验不一致：以 domain 为准，修正 UI。
- 若 golden 差异失败：更新基线需人工确认。
- 不得为通过测试而在 UI 层复制账务计算。

## 13. 阶段完成条件

1. §9 全部满足。
2. 测试命令已实际执行，输出已附。
3. PHASE_STATUS 更新。

## 14. 下一阶段交接要求

- 交接单需提供：页面清单、UseCase 清单、选择器组件 API、种子数据清单、Outbox 生成验证结果。
- PHASE-11 直接复用账户/分类选择器与表单校验。
