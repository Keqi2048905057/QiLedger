# Ledger 测试计划（TEST_PLAN）

| 项目 | 内容 |
| --- | --- |
| 版本 | v1.0（初稿，待 PHASE-17 最终修订） |
| 关联 | PROJECT_PLAN 第 3 节（G1-G6）与第 16 节、ACCOUNTING_RULES 第 12 节、SYNC_PROTOCOL 第 13 节、SECURITY 第 11 节 |

---

## 1. 测试策略与金字塔

```
        E2E / 发布验收（少量，覆盖黄金路径 + 关键异常）
      ── API 契约 + 集成（Pytest，覆盖全部端点）
    ── 组件测试（flutter_test widget，覆盖核心组件与页面状态）
  ── 单元测试（domain / services / util，最多）
```

| 层级 | 工具 | 范围 | 目标耗时 |
| --- | --- | --- | --- |
| 单元（客户端） | `flutter test` / `dart test` | `ledger_domain` 全部；工具类 | < 60s |
| 单元（服务端） | `pytest` | services / security / validators | < 60s |
| 集成（客户端） | `flutter test` + 内存 SQLite | Drift DAO、Repository、Outbox | < 120s |
| 组件（客户端） | `flutter_test` widget + golden | 组件与页面状态 | < 120s |
| API 契约 | `pytest` + `httpx` + Testcontainers/本地 PG | 全部端点 | < 180s |
| 同步 | 自定义 harness（双客户端实例 + 真实后端） | SY-T1..T12 | < 300s |
| E2E | `integration_test`（Android）+ Windows `flutter test integration_test` | 黄金路径 | < 600s |
| 性能 | 脚本基准 | 启动、列表滚动、DB 查询 | 手动 |

## 2. 覆盖率门槛

| 范围 | 行覆盖 | 分支覆盖 |
| --- | --- | --- |
| `packages/ledger_domain` | >= 90% | 账务引擎 >= 95% |
| `packages/ledger_data` | >= 80% | — |
| `apps/ledger_app/lib/application` | >= 75% | — |
| `backend/app/services`、`backend/app/core` | >= 85% | — |
| 整体 | >= 70% | — |

覆盖率由 CI 生成（客户端 `flutter test --coverage` + `lcov`；后端 `pytest --cov`），低于门槛即失败。

## 3. 客户端单元测试

### 3.1 账务引擎（最高优先级）

| 用例组 | 内容 |
| --- | --- |
| 余额 | 单账户收入/支出/退款/转账后的余额；跨时间点查询 |
| 转账 | 净资产不变；手续费计入支出；同账户拒绝；信用卡转出拒绝 |
| 退款 | 全额/部分/多次；超额拒绝；删除原交易被拒；退款归属分类 |
| 信用卡 | 刷卡后负债增加；还款后恢复；可用额度；超额还款 |
| 金额解析 | "0.01"、"12.5"、"12.555"(截断)、"1,234.56"、"abc"、"1e5"、超长 |
| 时区 | UTC+8 / UTC-5 / 夏令时切换的月边界 |
| 不变量 | INV-01..INV-08 属性测试（随机生成 1000 组） |

### 3.2 校验层

分类两级限制、账户类型不可变、名称长度、备注长度、日期范围、排序值冲突。

## 4. 客户端组件测试

| 对象 | 用例 |
| --- | --- |
| AmountKeypad | 输入序列、上限 9 位、小数点唯一、退格、运算 |
| MoneyText | 0/负数/超大/缩写 |
| TransactionTile | expense / income / refund / deleted 状态 |
| EmptyState / ErrorState / LoadingSkeleton | golden |
| TransactionForm | 必填校验、保存禁用、错误展示 |
| 冲突视图 | 差异高亮、三种按钮回调 |
| AdaptiveBuilder | compact/medium/expanded 快照 |

## 5. 本地数据库测试

| 用例 | 断言 |
| --- | --- |
| Schema 完整性 | 所有表/索引/约束存在（对比 `schema_v1.json`） |
| DAO CRUD | 增删改查、软删除过滤、排序 |
| Outbox 原子性 | 业务写入失败时 outbox 不入队 |
| 迁移 | v1 -> v2 测试（使用 `drift_dev` migration test） |
| 并发 | 写入与读取并发无死锁，WAL 开启 |
| 性能 | 10 万条交易下余额聚合 < 300ms（索引有效性） |

## 6. API 契约测试

| 类别 | 用例 |
| --- | --- |
| 认证 | 注册、登录、错误密码、刷新、旋转、重放、登出、踢设备 |
| 资源 CRUD | 每个资源 5 个动词（GET 列表/GET 详情/POST/PATCH/DELETE） |
| 校验 | 金额非法、转账同账户、分类三级、退款超额 |
| 分页 | page/page_size 边界、越界、排序白名单 |
| 幂等 | 同 `client_op_id` 重复 POST 返回首次结果 |
| 版本 | PATCH 携带错误 `base_version` 返回 409 |
| 越权 | 跨用户访问返回 404 |
| 限流 | 登录 11 次触发 429 |
| 错误模型 | 所有错误响应符合统一结构 |

**契约快照**：`tests/contract/openapi_snapshot.json` 由 CI 生成，diff 需人工确认。

## 7. 同步测试

直接执行 SYNC_PROTOCOL 第 13 节的 SY-T1 ~ SY-T12，并补充：

| 用例 | 期望 |
| --- | --- |
| 三设备同时写入同一账户 | 最终一致，冲突可见 |
| 大对象（note 1000 字） | 正常同步 |
| 批量 2000 条首次上传 | 分批推送成功，进度可见 |
| 服务端重启中断 | 客户端重试后一致 |
| 客户端卸载重装 | bootstrap 恢复全部数据 |

## 8. 安全测试

执行 SECURITY 第 11 节 SEC-01 ~ SEC-14，全部纳入自动化（除 SEC-14 为策略验证）。

## 9. 端到端与兼容性测试

### 9.1 E2E 黄金路径（PHASE-17）

1. 首次启动 -> 引导 -> 创建账户 -> 记一笔支出 -> 首页出现数据。
2. 转账 -> 账户余额正确。
3. 退款 -> 原交易显示已退款。
4. 设置预算 -> 超支提示。
5. 登录 -> 同步 -> 另一设备可见。
6. 导出 -> 清空 -> 导入 -> 数据恢复。

### 9.2 兼容性矩阵

| 平台 | 项目 | 最低要求 |
| --- | --- | --- |
| Android | 版本 | 8.0、10、13、15 |
| Android | 屏幕 | 360dp 宽、420dp 宽、平板 800dp（P1） |
| Android | 厂商 | 至少 2 个不同厂商 ROM |
| Windows | 版本 | 10 1809、11 |
| Windows | 缩放 | 100%、125%、150% |
| Windows | 分辨率 | 1366x768、1920x1080、2560x1440 |
| Windows | 窗口 | 最小 960x640、最大化 |

### 9.3 性能基准

| 指标 | 门槛 |
| --- | --- |
| Windows 冷启动到首页 | <= 3s |
| Android 冷启动到首页 | <= 2.5s（中端机） |
| 1000 条账单列表首屏 | <= 300ms |
| 滚动帧率 | >= 55 fps |
| 余额聚合（1 万条） | <= 200ms |
| 同步 200 条 push | <= 3s（局域网/正常网络） |

## 10. 缺陷管理与发布验收

| 级别 | 定义 | 发布要求 |
| --- | --- | --- |
| P0 | 数据丢失/错误账务/无法启动 | 零容忍 |
| P1 | 核心流程中断（如无法保存） | 零容忍 |
| P2 | 功能缺陷但可绕过 | <= 3 个且已记录 |
| P3 | UI/文案问题 | 允许 |

**发布验收清单（PHASE-18 前必须全部打勾）**

- [ ] G1 离线完整可用
- [ ] G2 账务等式零误差
- [ ] G3 双端同步一致
- [ ] G4 幂等与断点恢复
- [ ] G5 导出导入等价
- [ ] G6 性能达标
- [ ] 覆盖率门槛达成
- [ ] SEC-01..13 全绿
- [ ] SY-T1..T12 全绿
- [ ] 兼容性矩阵抽检通过
- [ ] 缺陷清单清零或已豁免并记录原因
- [ ] 备份恢复演练成功
- [ ] 部署文档可复现（另一台机器从零部署成功）

## 11. 测试数据与环境

| 项 | 规范 |
| --- | --- |
| 测试数据生成 | `tests/fixtures/seed_*.json`，包含 1000 条随机账单与边界样本 |
| 隔离 | 每个测试独立数据库（SQLite 内存 / PG 临时 schema） |
| 禁止 | 测试连接生产库；测试写入真实用户数据 |
| CI | 先单元 -> 集成 -> API -> E2E；失败即停（除 E2E 允许 flaky 重跑 1 次） |

## 12. 测试命令（各阶段必须可复现）

```bash
# 客户端
flutter pub get
flutter analyze
dart test packages/ledger_domain
flutter test --coverage

# 后端
cd backend
python -m pytest -q --cov=app --cov-report=term-missing
alembic upgrade head && alembic downgrade base && alembic upgrade head

# 同步集成（需要后端运行）
python -m pytest tests/integration/test_sync_e2e.py -q
```

## 13. 交付要求

每个阶段结束时必须提供：命令原文、输出摘要（通过/失败数量）、失败用例说明与处理结论、覆盖率数值（适用阶段）。