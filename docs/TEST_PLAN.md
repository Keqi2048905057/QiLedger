# Ledger 测试计划（TEST_PLAN）

| 项目 | 内容 |
| --- | --- |
| 版本 | **v1.1（PHASE-00-R1 整改版）** |
| 关联 | PROJECT_PLAN §3（G1–G6）/§16、ACCOUNTING_RULES §13、SYNC_PROTOCOL §13、SECURITY §11、UI_UX_SPEC §4 |
| 整改依据 | 审查 B-25（测试目录与命令）、B-26（测试命令与目标目录）、D-04（跨端一致性）、D-10（最低版本） |

---

## 1. 测试策略与金字塔

```
        E2E / 发布验收（少量，覆盖黄金路径 + 关键异常）
      ── API 契约 + 集成（Pytest，覆盖全部端点）
    ── 组件测试（flutter_test widget，覆盖核心组件与页面状态）
  ── 单元测试（domain / services / util，最多）
```

| 层级 | 工具 | 目录 | 目标耗时 |
| --- | --- | --- | --- |
| 单元（客户端 domain） | `dart test` | `client/packages/ledger_domain/test/` | < 60s |
| 单元（客户端 data） | `flutter test` | `client/packages/ledger_data/test/` | < 60s |
| 单元（服务端） | `pytest` | `backend/tests/unit/` | < 60s |
| 集成（客户端） | `flutter test` + 内存 SQLite | `client/packages/ledger_data/test/` | < 120s |
| 组件（客户端） | `flutter_test` widget + golden | `client/apps/ledger_app/test/`、`client/packages/ledger_ui/test/` | < 120s |
| API 契约 | `pytest` + `httpx` | `backend/tests/api/`、`tests/contract/` | < 180s |
| 同步 | 双客户端 harness + 真实后端 | `tests/e2e/` | < 300s |
| E2E | `integration_test` | `client/apps/ledger_app/integration_test/` | < 600s |
| 跨端一致性 | Dart + Python 双跑共享夹具 | `tests/fixtures/accounting/` | < 60s |
| 性能 | 脚本基准 | `scripts/perf/` | 手动 |

> **目录硬约束**：Dart 测试**只能**在 Dart/Flutter 目录下由 `dart test` / `flutter test` 执行；Python 测试**只能**在 `backend/tests/`、`tests/contract/`、`tests/e2e/` 下由 `pytest` 执行。禁止交叉执行。

## 2. 覆盖率门槛

| 范围 | 行覆盖 | 分支覆盖 |
| --- | --- | --- |
| `client/packages/ledger_domain` | ≥ 90% | 账务引擎 ≥ 95% |
| `client/packages/ledger_data` | ≥ 80% | — |
| `client/apps/ledger_app/lib/application` | ≥ 75% | — |
| `backend/app/services`、`backend/app/core` | ≥ 85% | — |
| 整体 | ≥ 70% | — |

覆盖率由 CI 生成（`flutter test --coverage` + `lcov`；`pytest --cov`），低于门槛即失败。

## 3. 客户端单元测试

### 3.1 账务引擎（最高优先级）

| 用例组 | 内容 |
| --- | --- |
| 余额 | 单账户收入/支出/退款/转账后的余额；跨日期点查询 |
| 转账 | 净资产不变；手续费计入支出；同账户拒绝；信用卡转出拒绝；`fee_minor=0` 不生成交易 |
| 退款 | 全额/部分/多次；超额拒绝；删除原交易被拒；退款归属分类；**退款计入自身月份** |
| 信用卡 | 刷卡/还款（全额、部分、超额）/可用额度/额度耗尽；**净资产包含正余额负债账户**（INV-08） |
| 净资产 | `include_in_net_worth=false` 排除；贷款正余额计入 |
| 金额解析 | `"0.01"`、`"12.5"`、`"12.555"`(截断)、`"1,234.56"`、`"abc"`、`"1e5"`、超长 |
| 时区 | UTC+8 / UTC-5 月边界；DST gap（2026-03-08 02:30 US）与 fold（2026-11-01 01:30 US） |
| 不变量 | INV-01 ~ INV-11 属性测试（随机 1000 组） |

### 3.2 校验层

分类两级、账户类型不可变、名称/备注长度、日期范围、排序值、币种（仅 CNY）、时间锚点自洽。

## 4. 客户端组件测试

| 对象 | 用例 |
| --- | --- |
| AmountKeypad | 输入序列、9 位上限、小数点唯一、退格、运算 |
| MoneyText | 0 / 负数 / 超大 / 缩写 |
| TransactionTile | expense / income / refund / deleted |
| EmptyState / ErrorState / LoadingSkeleton | golden |
| TransactionForm | 必填校验、保存禁用、错误展示 |
| **RepaymentForm** | 全额默认、部分金额、超额警告、非法账户过滤 |
| **DeviceTile** | 当前设备标记、移除二次确认 |
| ConflictDiffView | 差异高亮、F 级字段标记、三种按钮回调 |
| AdaptiveBuilder | compact/medium/expanded 快照 |

## 5. 本地数据库测试

| 用例 | 断言 |
| --- | --- |
| Schema 完整性 | 所有表/索引/约束存在（对比 `schema_v1.json`） |
| DAO CRUD | 增删改查、软删除过滤、排序 |
| Outbox 原子性 | 业务写入失败时 outbox 不入队 |
| **Outbox 折叠** | 删除→恢复不被折叠成永久删除；`base_version`/`base_payload` 继承最早基线 |
| 三列版本语义 | 本地编辑只增 `local_revision`，`version`/`sync_base_version` 不变 |
| 迁移 | v1 → v2（`drift_dev` migration test） |
| 并发 | 读写并发无死锁；WAL 开启 |
| 性能 | 10 万条交易下余额聚合 < 300ms |
| Windows 路径 | 数据库位于 `%LOCALAPPDATA%\Ledger\data\` |
| 单实例 | 第二个进程打开同一目录被拒绝 |

## 6. API 契约测试

| 类别 | 用例 |
| --- | --- |
| 认证 | 注册、登录、错误密码、刷新、旋转、重放、登出、**设备列表/移除** |
| 资源 CRUD | 每资源 6 个动作（列表/详情/创建/更新/删除/恢复） |
| 校验 | 金额非法、转账同账户、分类三级、退款超额、币种非法、时间锚点不自洽 |
| 分页 | page/page_size 边界、越界、排序白名单 |
| 幂等 | 同 `client_op_id` 重复 POST 返回首次结果；同 id 不同 payload → 409 |
| 版本 | PATCH/DELETE/恢复携带错误 `base_version` → 409 |
| 越权 | 跨用户访问 404 |
| 限流 | 登录 11 次触发 429 |
| 错误模型 | 所有错误响应符合统一结构，且错误码全部在 API_SPEC §1.3 表内 |

**契约快照**：`tests/contract/openapi_snapshot.json` 由 CI 生成，diff 需人工确认。

## 7. 同步测试（详见 SYNC_PROTOCOL §13）

执行 SY-T1 ~ SY-T22 全表。补充：

| 用例 | 期望 |
| --- | --- |
| 三设备同时写同一账户 | 最终一致，冲突可见 |
| 大对象（note 1000 字） | 正常同步 |
| 批量 2000 条首次上传 | 分批推送成功 |
| 服务端重启中断 | 客户端重试后一致 |
| 客户端卸载重装 | bootstrap + 设备 id 复用后能收到自身历史写入（PL-06） |
| **手续费一致性** | `transfers.fee_minor` 与其手续费交易金额始终相等（INV-10） |

## 8. 安全测试

执行 SECURITY §11 的 SEC-01 ~ SEC-19，全部纳入自动化（SEC-14 为策略验证）。

## 9. 端到端与兼容性测试

### 9.1 E2E 黄金路径（PHASE-17）

1. 首次启动 → 引导 → 创建账户 → 记一笔支出 → 首页出现数据（**全程无网络**）。
2. 转账 → 账户余额正确。
3. 退款 → 原交易显示已退款。
4. **信用卡还款（部分）→ 应还与可用额度更新**。
5. 设置预算 → 超支提示。
6. 登录 → 合并本地数据 → 同步 → 另一设备可见。
7. 导出 → 清空 → 导入 → 数据恢复。
8. **移除另一设备 → 该设备同步暂停但数据保留**。

### 9.2 兼容性矩阵（依 D-10）

| 平台 | 项目 | 最低要求 |
| --- | --- | --- |
| Android | 版本 | **10（API 29）**、12、14、15 |
| Android | 屏幕 | 360dp 宽、420dp 宽、平板 800dp（P1） |
| Android | 厂商 | 至少 2 个不同厂商 ROM |
| Windows | 版本 | **10 22H2、11** |
| Windows | 缩放 | 100%、125%、150% |
| Windows | 分辨率 | 1366×768、1920×1080、2560×1440 |
| Windows | 窗口 | 最小 960×640、最大化 |

> Windows 10 21H2 及更早版本**不在**支持范围（Q-20 待 PHASE-06 验证后确认）。

### 9.3 性能基准

| 指标 | 门槛 |
| --- | --- |
| Windows 冷启动到首页 | ≤ 3s |
| Android 冷启动到首页 | ≤ 2.5s（中端机） |
| 1000 条账单列表首屏 | ≤ 300ms |
| 滚动帧率 | ≥ 55 fps |
| 余额聚合（1 万条） | ≤ 200ms |
| 同步 200 条 push | ≤ 3s |

## 10. 缺陷管理与发布验收

| 级别 | 定义 | 发布要求 |
| --- | --- | --- |
| P0 | 数据丢失/错误账务/无法启动 | 零容忍 |
| P1 | 核心流程中断 | 零容忍 |
| P2 | 功能缺陷但可绕过 | ≤ 3 个且已记录 |
| P3 | UI/文案问题 | 允许 |

**发布验收清单（PHASE-18 前必须全部打勾）**

- [ ] G1 离线完整可用（含匿名模式）
- [ ] G2 账务等式零误差 + **Dart/Python 派生值一致**
- [ ] G3 双端同步一致
- [ ] G4 幂等与断点恢复
- [ ] G5 导出导入等价
- [ ] G6 性能达标
- [ ] 覆盖率门槛达成
- [ ] SEC-01~19 全绿
- [ ] SY-T1~T22 全绿
- [ ] 兼容性矩阵抽检通过（Android 10+ / Win10 22H2+）
- [ ] 缺陷清单清零或已豁免并记录原因
- [ ] 备份恢复演练成功（WAL 安全备份）
- [ ] 部署文档可复现

## 11. 测试数据与环境

| 项 | 规范 |
| --- | --- |
| 共享夹具 | `tests/fixtures/accounting/*.json`（账务）、`tests/fixtures/sync/field_tiers.json`（字段分级）、`tests/fixtures/dst_cases.json` |
| 随机数据 | `tests/fixtures/seed_*.json`，1000 条随机账单与边界样本 |
| 隔离 | 每测试独立数据库（SQLite 内存 / PG 临时 schema） |
| 禁止 | 测试连接生产库；测试写入真实用户数据 |
| CI | 单元 → 集成 → API → E2E；失败即停（E2E 允许 flaky 重跑 1 次） |

## 12. 测试命令（**与真实目录一致**，B-25/B-26）

```bash
# ── 客户端 ──────────────────────────────────────────────
cd client && flutter pub get                 # workspace 根
cd client && flutter analyze

cd client/packages/ledger_domain && dart test
cd client/packages/ledger_domain && dart test --coverage=coverage \
  && dart run coverage:format_coverage --lcov --in=coverage --out=coverage/lcov.info

cd client/packages/ledger_data && flutter test
cd client/packages/ledger_ui   && flutter test
cd client/apps/ledger_app      && flutter test
cd client/apps/ledger_app      && flutter test integration_test/<name>_test.dart -d <device>

# ── 后端 ────────────────────────────────────────────────
cd backend && python -m pytest -q --cov=app --cov-report=term-missing
cd backend && alembic upgrade head && alembic downgrade base && alembic upgrade head

# ── 跨端（Python 侧）──────────────────────────────────────
cd backend && python -m pytest ../tests/contract -q
cd backend && python -m pytest ../tests/e2e -q

# ── 跨端一致性（D-04）───────────────────────────────────────
cd client/packages/ledger_domain && dart test test/shared_fixture_test.dart
cd backend && python -m pytest tests/unit/test_shared_fixture.py -q
# 两侧必须读取同一批 tests/fixtures/accounting/*.json 并输出一致结果

# ── 静态一致性检查 ─────────────────────────────────────────
pwsh -File scripts/check_consistency.ps1
```

## 13. 交付要求

每个阶段结束时必须提供：命令原文、输出摘要（通过/失败数量）、失败用例说明与处理结论、覆盖率数值（适用阶段）。**未运行不得标记完成**。