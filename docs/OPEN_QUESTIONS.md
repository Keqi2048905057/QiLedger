# Ledger 待确认事项登记表（OPEN_QUESTIONS）

用途：集中登记所有"尚未确认的技术决策"与"发现的技术冲突"。任何 Agent 不得在未经确认的情况下把这里的条目当作已冻结决策，也不得在文档中悄悄删除条目——只允许追加"处理结果"。

| 字段 | 说明 |
| --- | --- |
| 状态 | `OPEN` 未决 / `DECIDED` 已决（需填决策人+日期）/ `DEFERRED` 推迟到某阶段 / `VOID` 作废 |

---

## 一、待决策（技术）

| ID | 事项 | 现状 | 建议方案 | 决策影响 | 建议决策阶段 | 状态 |
| --- | --- | --- | --- | --- | --- | --- |
| Q-01 | 主数据库 PostgreSQL vs MySQL | 候选主方案 PostgreSQL，要求做适用性比较 | PostgreSQL 16 + JSONB + 原生 `jsonb` 冲突日志字段（见 ADR-001） | 影响 DATABASE.md、Alembic 迁移、同步冲突存储 | PHASE-03 前 | OPEN |
| Q-02 | Drift 是否使用代码生成 | 未定 | 使用 `drift_dev` + `build_runner`，schema 版本显式管理 | 影响 PHASE-09 工程结构 | PHASE-06 | OPEN |
| Q-03 | Riverpod 版本与 codegen | 未定 | `flutter_riverpod` + `riverpod_generator` | 影响 PHASE-07 provider 写法 | PHASE-06 | OPEN |
| Q-04 | 本地数据库加密时机 | 未定 | MVP 预留 `KeyProvider` 接口，P1 接 SQLCipher | 影响 PHASE-09/16 | PHASE-09 | OPEN |
| Q-05 | Windows 分发形态 | 未定 | ZIP 绿色版 + MSIX 二选一，PHASE-18 定 | 影响 PHASE-18 打包流水线 | PHASE-18 | OPEN |
| Q-06 | Android 后台同步 | 未定 | MVP 仅前台同步，P1 引入 WorkManager | 影响 PHASE-15 范围 | PHASE-15 | OPEN |
| Q-07 | 同步冲突策略细节 | 方案已给（LWW + 金额字段人工） | 需人工确认"金额冲突是否允许自动解决" | 影响 PHASE-15 验收 | PHASE-04 | OPEN |
| Q-08 | 品牌与包名 | 未定 | `com.<owner>.ledger` / 应用 ID 待定 | 影响脚手架与签名 | PHASE-06 | OPEN |
| Q-09 | 账户余额是"派生"还是"冗余缓存" | 文档定为派生（唯一真值） | 允许 P1 增加只读缓存列但必须可重算 | 影响 PHASE-08/09 | PHASE-03 | OPEN |
| Q-10 | 服务端是否复用客户端账务计算 | 当前 ARCHITECTURE 定为 domain 唯一实现、服务端只校验与聚合，隐含两处规则维护 | A. 维持现状 + 两端一致性测试（建议）；B. 抽取共享规则描述文件供两端加载；C. 服务端另写一份计算（禁止） | 影响 ARCHITECTURE 4.3、PHASE-14、PHASE-17 | PHASE-02 | OPEN |

## 二、已发现的技术冲突 / 差异点

| ID | 冲突描述 | 影响 | 处理建议 | 状态 |
| --- | --- | --- | --- | --- |
| C-01 | 要求"Android 与 Windows 共用同一套核心业务逻辑"，但 Flutter 桌面端仍为独立进程，不能共享内存状态 | 同步必须走网络，不能假设共享 | 已在 SYNC_PROTOCOL 明确：端间一致性仅靠 API | 已记录 |
| C-02 | "本地离线记账"与"云端数据保存"并存，弱网/断网下的云端一致性 | 必须 Outbox + 幂等 | 已在架构与同步协议采用 | 已记录 |
| C-03 | Drift 新版（≥2.32）原生平台已无需 `sqlite3_flutter_libs`，而部分教程仍要求该依赖 | 可能导致多余依赖与版本冲突 | 以官方文档为准：直接使用 `package:sqlite3` + `drift/native`，不为"新颖性"添加废弃依赖 | 已记录 |
| C-04 | 金额"整数最小单位"与多币种（JPY 0 位小数、KWD 3 位小数）冲突 | 影响字段设计 | MVP 单币种固定 CNY(2)；P2 引入 `currency_scale` 字段，金额仍为整数 | 已记录 |
| C-05 | 软删除 + 唯一约束（如分类名唯一）冲突 | 重建同名分类可能失败 | 唯一索引使用部分索引 `WHERE deleted_at IS NULL` | 已记录 |
| C-06 | 用 `updated_at` 做 LWW 依赖客户端时钟 | 设备时钟偏移导致错误覆盖 | 服务端记录 `server_updated_at` 作为仲裁基准，客户端时间仅作提示 | 已记录 |

## 三、人工确认清单（本轮需要发起人回复）

1. Q-01 是否同意 PostgreSQL 作为主数据库（同意后 ADR-001 转 Accepted）。
2. Q-07 金额类字段冲突是否需要人工介入，还是可接受"以服务端最后写入为准"。
3. Q-08 包名/应用名/发布者名称。
4. 是否同意 PHASE-00 结束后暂停，等待审核再启动 PHASE-01。