# PHASE-07 Flutter 应用外壳

| 字段 | 内容 |
| --- | --- |
| 阶段编号 | PHASE-07 |
| 阶段名称 | Flutter 应用外壳（双端导航、主题、占位页、设备管理页壳） |
| 阶段类型 | 代码 |
| 前置依赖 | PHASE-05、PHASE-06 COMPLETED |
| 当前状态 | NOT_STARTED |

---

## 0. 开卷确认（AGENTS.md §0 强制）

| # | 动作 | 完成 |
| --- | --- | --- |
| 1 | 完整阅读 `AGENTS.md` | [ ] |
| 2 | 阅读 `management/PHASE_STATUS.md`（确认 05、06 为 COMPLETED） | [ ] |
| 3 | 阅读 `management/PHASE_DEPENDENCIES.md` | [ ] |
| 4 | 阅读本提示词 §3 全部"必读文档" | [ ] |
| 5 | 阅读 `docs/ARCHITECTURE.md` §6 依赖矩阵 | [ ] |
| 6 | 填写 `management/HANDOFF_TEMPLATE.md` 第 0 节 | [ ] |

## 1. 阶段目标

1. 建立 Android 与 Windows 均可启动的完整应用外壳：主题、路由、双端导航、**21 个占位页**。
2. 落地设计令牌与 `AdaptiveBuilder`，为后续业务页面提供稳定骨架。
3. **不实现任何业务逻辑**（无数据库、无网络、无真实数据）。

## 2. 前置依赖

- PHASE-05 `COMPLETED`（设计基线与令牌，21 页清单冻结）。
- PHASE-06 `COMPLETED`（workspace 脚手架、依赖审批、包名确认）。

## 3. 必读文档

| 文档 | 关注章节 |
| --- | --- |
| `AGENTS.md` | §0、§3 A-08（平台差异集中）、§4 命名 |
| `management/PHASE_STATUS.md` / `management/PHASE_DEPENDENCIES.md` / `management/DECISION_LOG.md` | 全文（DL-07 设置项归属、DL-08 设备管理归属） |
| `docs/UI_UX_SPEC.md` | §2 信息架构、§3 平台差异、§4 页面清单（P01–P21）、§5 令牌、§8 文案 |
| `docs/UI_COMPONENTS.md` | §1 分层、§2 组件、§3 导航映射（21 行） |
| `docs/ARCHITECTURE.md` | §3.4 状态管理、§3.5 路由 |
| `docs/PRD.md` | FR-10-8 设备管理 UI、FR-12-1 主题、FR-12-2 货币符号 |

## 4. 详细执行任务

| 序号 | 任务 | 要点 |
| --- | --- | --- |
| T-07-1 | 实现 `LedgerTokens` ThemeExtension（浅色/深色双套） | 值来自 UI_UX_SPEC §5 |
| T-07-2 | 实现 ThemeData 工厂（Material 3、字体、组件默认样式） | 明暗切换可用 |
| T-07-3 | 实现 GoRouter 路由树（shell route + **21 个占位路由**） | 路径与 SPEC §4 一致 |
| T-07-4 | 实现 Android 外壳：`ScaffoldWithNavBar`（5 tab + 中央 FAB） | 首页/账单/统计/设置 + FAB |
| T-07-5 | 实现 Windows 外壳：`ScaffoldWithRail`（NavigationRail 可展开收起） | 记住收起状态 |
| T-07-6 | 实现 `AdaptiveBuilder`（compact/medium/expanded） | 唯一断点判断点 |
| T-07-7 | 实现 **21 个占位页**（标题 + 空态组件），含 **P03 合并进度**、**P10 还款**、**P20 设备管理** | 可导航、可返回 |
| T-07-8 | 实现 L1 组件（EmptyState / ErrorState / LoadingSkeleton / SectionCard / MoneyText / AppButton / AppIconButton / AppTextField / StatusBadge） | golden 测试 |
| T-07-9 | 实现 L2 组件中的纯展示件（DeviceTile、ProgressBanner、StatCard 等无数据版） | 通过参数注入假数据 |
| T-07-10 | 实现设置页"主题切换"（浅色/深色/跟随系统）+ **货币符号与小数位设置项**（DL-07：PHASE-07 归属） | 持久化到内存（P1 落库） |
| T-07-11 | Windows 单实例检测（命名互斥体）与窗口最小尺寸 960×640 | 平台代码放 `lib/platform/windows` |
| T-07-12 | 接入 `flutter_secure_storage` 的占位封装（不存真实令牌） | 接口预留 |
| T-07-13 | 编写路由与组件 golden/widget 测试 | PHASE-07 测试清单 |
| T-07-14 | 更新台账 | `management/*` |

## 5. 允许修改范围

- `client/apps/ledger_app/**`、`client/packages/ledger_ui/**`。
- `client/apps/ledger_app/test/**`、`client/packages/ledger_ui/test/**`、`integration_test/**`。
- 平台配置（仅名称、图标、窗口尺寸、单实例）。

## 6. 禁止修改范围

- 不得实现账户/交易/预算/统计的真实功能（仅占位页）。
- 不得在 `ledger_domain`/`ledger_data` 中写业务代码（保持空壳或仅类型）。
- 不得引入数据库或网络依赖的实际使用。
- 不得修改设计令牌值而不走 PHASE-05 修订。
- 不得增删页面（21 页清单冻结）。

## 7. 技术约束

1. 所有颜色/间距来自 `ThemeExtension`，禁止硬编码 `Color(0xFF...)`。
2. `Platform.isAndroid` / `isWindows` 仅可出现于 `lib/platform/` 与 `layout/`。
3. 每个页面必须有 `key`（测试可达）。
4. 不得用 `setState` 管理全局状态；页面内局部状态允许。
5. 图标使用 Material Symbols（PHASE-05 结论）。
6. 21 个占位页的 `key` 命名与 `P01`~`P21` 对应，便于机械检查。

## 8. 预期交付文件

```
client/apps/ledger_app/lib/
  main.dart  app.dart
  di/providers.dart
  router/app_router.dart
  router/shell/{android_shell,windows_shell}.dart
  layout/adaptive_builder.dart
  presentation/pages/
    onboarding/  auth/  merge/  dashboard/  transactions/  compose/  refund/  repayment/
    accounts/  accounts_detail/  categories/  stats/  budget/  settings/  settings_devices/
    trash/  conflicts/  sync_status/
  platform/{android,windows}/*.dart
client/packages/ledger_ui/lib/
  tokens/ledger_tokens.dart
  components/{app_button,app_text_field,app_icon_button,money_text,status_badge,section_card,
              empty_state,error_state,loading_skeleton,device_tile,progress_banner}.dart
client/apps/ledger_app/test/          # 路由与组件测试
client/apps/ledger_app/integration_test/
```

## 9. 验收标准

1. `flutter run -d windows` 启动成功，侧栏导航可切换全部 21 页。
2. `flutter run -d <android>` 启动成功，底部导航与 FAB 可用。
3. 主题切换（浅/深/跟随系统）立即生效，无闪烁。
4. 断点切换（拖拽窗口宽度）在 600 / 1024 处正确切换布局。
5. 所有占位页无溢出（`flutter analyze` 无相关 lint，运行无 RenderFlex overflow）。
6. Windows 窗口无法缩小于 960×640；第二实例被拒绝并聚焦已有窗口。
7. L1 组件 golden 测试通过；21 个页面路由测试通过（每个页面可到达）。
8. 未引入任何业务数据读写。
9. **设置页存在"货币符号/小数位"，不存在"服务器地址"**（E-05）。

## 10. 测试要求

```bash
cd client && flutter pub get && flutter analyze
cd client/packages/ledger_ui && flutter test
cd client/apps/ledger_app   && flutter test
cd client/apps/ledger_app   && flutter test --update-goldens   # 首次生成基线，之后仅校验
cd client/apps/ledger_app   && flutter run -d windows          # 人工冒烟
cd client/apps/ledger_app   && flutter run -d <android-device> # 人工冒烟
```

附输出摘要与截图（`writeups/phase-07/`）。

## 11. 人工确认事项

1. 视觉呈现是否符合预期（截图评审）。
2. Android 底部 5 项分配（账户/预算入口位置）。
3. 是否同意 Windows 单实例策略。
4. 设备管理页的入口层级（设置 → 账号与同步 → 设备管理）。

## 12. 失败处理要求

- 若 Windows 构建失败：记录 CMake/VS 依赖缺失信息与安装步骤，状态 `BLOCKED`。
- 若 Android 设备不可用：至少保证 `flutter build apk --debug` 成功并记录。
- golden 因字体差异失败：固定测试字体环境并记录。
- **不得**用"后续阶段会修"来掩盖页面缺失。

## 13. 阶段完成条件

1. §9 全部满足。
2. 双端截图或启动日志留存（`writeups/phase-07/`）。
3. 测试命令已实际运行，输出入交接单。
4. PHASE_STATUS 更新为 `REVIEW_REQUIRED`（或人工写入 `COMPLETED`）。

## 14. 下一阶段交接要求

- 交接单需提供：路由树、21 页导航映射、组件清单、测试命令与结果、已知平台差异、设备管理页壳说明。
- PHASE-09/10/11/12 直接在这些占位页中填充业务内容，不得重构外壳。
