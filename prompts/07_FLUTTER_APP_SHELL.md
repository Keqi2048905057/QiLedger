# PHASE-07 Flutter 应用外壳

| 字段 | 内容 |
| --- | --- |
| 阶段编号 | PHASE-07 |
| 阶段名称 | Flutter 应用外壳（双端导航、主题、占位页） |
| 阶段类型 | 代码 |
| 前置依赖 | PHASE-05、PHASE-06 COMPLETED |

---

## 1. 阶段目标

1. 建立 Android 与 Windows 均可启动的完整应用外壳：主题、路由、双端导航、占位页。
2. 落地设计令牌与 `AdaptiveBuilder`，为后续业务页面提供稳定骨架。
3. **不实现任何业务逻辑**（无数据库、无网络、无真实数据）。

## 2. 前置依赖

- PHASE-05 `COMPLETED`（设计基线与令牌）。
- PHASE-06 `COMPLETED`（脚手架与依赖）。

## 3. 必读文档

- `docs/UI_UX_SPEC.md` §2 信息架构、§3 平台差异、§5 令牌。
- `docs/UI_COMPONENTS.md` §1 分层、§3 导航映射。
- `docs/ARCHITECTURE.md` §3.2 状态管理、§3.3 路由。
- `AGENTS.md` §3 A-08（平台差异集中）。

## 4. 详细执行任务

| 序号 | 任务 | 要点 |
| --- | --- | --- |
| T-07-1 | 实现 `LedgerTokens` ThemeExtension（浅色/深色双套） | 值来自 UI_UX_SPEC §5 |
| T-07-2 | 实现 ThemeData 工厂（Material 3，字体、颜色、组件默认样式） | 明暗切换可用 |
| T-07-3 | 实现 GoRouter 路由树（含 shell route 与全部占位路由） | 路径与 SPEC §2 一致 |
| T-07-4 | 实现 Android 外壳：`ScaffoldWithNavBar`（5 tab + 中央 FAB） | 首页/账单/统计/设置 + FAB |
| T-07-5 | 实现 Windows 外壳：`ScaffoldWithRail`（NavigationRail 可展开收起） | 记住收起状态 |
| T-07-6 | 实现 `AdaptiveBuilder`（compact/medium/expanded） | 唯一断点判断点 |
| T-07-7 | 实现 15 个占位页（标题 + 空态组件） | 可导航、可返回 |
| T-07-8 | 实现 `EmptyState` / `ErrorState` / `LoadingSkeleton` / `SectionCard` 等 L1 组件 | golden 测试 |
| T-07-9 | 实现设置页"主题切换"（浅色/深色/跟随系统）并持久化到内存（P1 持久化） | 立即可见 |
| T-07-10 | Windows 单实例检测与窗口最小尺寸（960x640） | 平台代码放 `lib/platform/windows` |
| T-07-11 | 接入 `flutter_secure_storage` 的占位封装（不存真实令牌） | 接口预留 |
| T-07-12 | 编写路由与组件 golden/widget 测试 | PHASE-07 测试清单 |

## 5. 允许修改范围

- `client/apps/ledger_app/**`、`client/packages/ledger_ui/**`。
- `client/apps/ledger_app/test/**`。
- 如平台配置需要，可修改 `android/**`、`windows/**`（仅名称、图标、窗口尺寸）。

## 6. 禁止修改范围

- 不得实现账户/交易/预算/统计的真实功能（仅占位页）。
- 不得在 `ledger_domain` / `ledger_data` 中写业务代码（保持空壳或仅类型）。
- 不得引入数据库或网络依赖的实际使用。
- 不得修改设计令牌值而不走 PHASE-05 修订。

## 7. 技术约束

1. 所有颜色/间距来自 `ThemeExtension`，禁止硬编码 `Color(0xFF...)`。
2. `Platform.isAndroid` / `isWindows` 仅可出现于 `lib/platform/` 与 `layout/`。
3. 每个页面必须有 `key`（测试可达）。
4. 不得使用 `setState` 管理全局状态；页面内局部状态允许。
5. 图标使用 Material Symbols（PHASE-05 结论）。

## 8. 预期交付文件

```
client/apps/ledger_app/lib/
  main.dart
  app.dart
  di/providers.dart
  router/app_router.dart
  router/shell/android_shell.dart
  router/shell/windows_shell.dart
  layout/adaptive_builder.dart
  presentation/pages/{home,transactions,compose,accounts,accounts_detail,stats,budget,settings,settings_*,trash,conflicts,login,onboarding}/*.dart
  platform/{android,windows}/*.dart
client/packages/ledger_ui/lib/
  tokens/ledger_tokens.dart
  components/{empty_state,error_state,loading_skeleton,section_card,money_text,app_button}.dart
```

## 9. 验收标准

1. `flutter run -d windows` 启动成功，侧栏导航可切换全部页面。
2. `flutter run -d <android>` 启动成功，底部导航与 FAB 可用。
3. 主题切换（浅/深/跟随系统）立即生效，无闪烁。
4. 断点切换（拖拽窗口宽度）在 600 / 1024 处正确切换布局。
5. 所有占位页无溢出（`flutter analyze` 无 overflow 相关 lint，运行无 RenderFlex overflow）。
6. Windows 窗口无法缩小于 960x640。
7. L1 组件 golden 测试通过。
8. 未引入任何业务数据读写。

## 10. 测试要求

```bash
flutter analyze
flutter test                                  # 组件与路由测试
flutter test --update-goldens                 # 首次生成基线，之后仅校验
flutter run -d windows                        # 人工冒烟
flutter run -d <android-device>               # 人工冒烟
```

## 11. 人工确认事项

1. 视觉呈现是否符合预期（截图评审）。
2. Android 底部 5 项的具体分配（账户/预算的入口位置）。
3. 是否同意 Windows 单实例策略。

## 12. 失败处理要求

- 若 Windows 构建失败：记录 CMake/VS 依赖缺失信息，提供安装步骤，状态保持 `BLOCKED`。
- 若 Android 设备不可用：至少保证 `flutter build apk --debug` 成功并记录。
- golden 测试因字体差异失败：记录平台字体差异并固定测试字体环境。

## 13. 阶段完成条件

1. 第 9 节全部满足。
2. 双端截图或启动日志留存（放 `writeups/phase-07/`）。
3. PHASE_STATUS 更新，状态 REVIEW_REQUIRED。

## 14. 下一阶段交接要求

- 交接单需提供：路由树、导航映射、组件清单、测试命令与结果、已知平台差异。
- PHASE-10/11/12 直接在这些占位页中填充业务内容，不得重构外壳。