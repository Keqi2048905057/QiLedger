# Ledger 系统架构设计（ARCHITECTURE）

| 项目 | 内容 |
| --- | --- |
| 版本 | **v1.1（PHASE-00-R1 整改版）** |
| 输入 | PROJECT_PLAN v1.1、PRD v1.1、ADR-001 |
| 输出 | 客户端/后端模块边界、依赖规则、数据流、部署拓扑、扩展点 |
| 整改依据 | 审查 B-23（workspace/目录）、B-24（CI 目录）、B-25（测试目录）、B-27（阶段必读）、C 类（Refresh 并发、派生值） |

---

## 1. 架构原则

| ID | 原则 | 落地方式 |
| --- | --- | --- |
| P-01 | 离线优先 | 读永远先读本地；写先落本地事务；网络只负责副本传输 |
| P-02 | 账务规则唯一来源 | 规则文档唯一（`ACCOUNTING_RULES.md`）；**实现为 Dart + Python 两套**，以共享夹具保证一致（D-04） |
| P-03 | 依赖方向向内 | presentation → application → domain；data 实现 domain 定义的接口 |
| P-04 | 端间不共享存储 | 手机与 PC 各自 SQLite；云端只经 API 访问 |
| P-05 | 可测试优先 | 账务引擎为纯 Dart 函数，无 IO、无 Flutter、无全局状态 |
| P-06 | 显式优于隐式 | Schema 变更走迁移，契约变更走 OpenAPI + ADR |
| P-07 | 最小依赖 | 新增依赖必须说明解决了哪个已证实问题，并走审批登记（PROJECT_PLAN §9.1） |

> **P-02 修正说明**：v1.0 写作"账务计算只在 `ledger_domain`，服务端不得复制实现"，但服务端必须独立校验（不能信任客户端），实际必然存在两套实现。D-04 已明确：**规则文档单一 + 双端实现 + 共享 JSON 夹具 + 跨端一致性检查**。这是本轮对 P-02/A-02 的正式修正。

## 2. 系统总览

```
┌──────────────────────── Android (Flutter) ────────────────────────┐   ┌──────────────── Windows (Flutter) ─────────────────┐
│ Presentation  pages/widgets/adaptive                              │   │ 同一套 presentation，Windows 适配布局               │
│ Application   usecases                                            │   │ 同一套 application                                  │
│ Domain        ledger_domain（纯 Dart，共享 package）                │   │ 同一套 domain                                       │
│ Data          repository impl / drift dao / outbox / sync / dio     │   │ 同一套 data                                          │
│ Platform      KeyStore, file picker, 通知                          │   │ DPAPI, file picker, 单实例锁                        │
└───────────────┬────────────────────────────────────────────────────┘   └──────────────┬───────────────────────────────┘
                │                                     HTTPS / JSON
                └───────────────────────────┬─────────────────────────┘
                                            ▼
┌──────────────────────────── Backend (FastAPI) ────────────────────────────────────────────┐
│ Edge      Nginx（TLS 终止、限速、静态）                                                      │
│ API       routers/ (auth, users, devices, accounts, categories, transactions, transfers,  │
│                     budgets, stats, export, sync)                                        │
│ Cross     deps/ (get_current_user, require_device, rate_limit, db session, idempotency)   │
│ Service   services/ (auth_service, accounting_validator, sync_service, conflict_service,  │
│                      stats_service, export_service)                                      │
│ Data      models/ (SQLAlchemy), repositories/, audit/                                     │
│ Infra     PostgreSQL 16, (可选 P1: Redis 限流/缓存), Alembic 迁移（backend/alembic/）        │
└───────────────────────────────────────────────────────────────────────────────────────────┘
```

> Redis 标注为 **P1 可选**；MVP 限流使用进程内令牌桶（原则 P-07）。

## 3. 客户端架构

### 3.1 包结构（Flutter monorepo，**pub workspace**）

```
client/
├── pubspec.yaml                     # workspace 根：workspace: [apps/ledger_app, packages/*]
├── analysis_options.yaml            # 全仓统一 lint（strict-casts / strict-raw-types）
├── apps/
│   └── ledger_app/                  # 唯一可运行应用（android + windows 两个 target）
│       ├── pubspec.yaml
│       ├── lib/main.dart
│       ├── lib/app.dart
│       ├── lib/di/providers.dart
│       ├── lib/router/app_router.dart
│       ├── lib/router/shell/{android_shell,windows_shell}.dart
│       ├── lib/layout/adaptive_builder.dart
│       ├── lib/presentation/{pages,widgets,theme}/
│       ├── lib/application/{account,category,transaction,transfer,refund,sync,budget,stats}/
│       ├── lib/data/{repository_impl,api_client,db_wiring,export,import,backup}/
│       ├── lib/platform/{android,windows}/
│       ├── android/  windows/
│       ├── test/                     # flutter_test 组件/页面测试
│       └── integration_test/         # 端到端（需设备/桌面）
└── packages/
    ├── ledger_domain/                # 纯 Dart：实体、值对象、账务引擎、校验、错误类型
    ├── ledger_data/                  # Drift schema/DAO、Repository impl、Outbox、SyncEngine、Dio client
    └── ledger_ui/                     # 设计令牌、通用组件、图表封装（无业务）
```

> **B-23 修正**：v1.0 未声明 workspace 根；现明确 `client/pubspec.yaml` 为 workspace 根（Dart 3.6+ pub workspaces），所有子包通过 `resolution: workspace` 继承依赖版本。

### 3.2 分层职责

| 层 | 位置 | 允许依赖 | 禁止 |
| --- | --- | --- | --- |
| Domain | `packages/ledger_domain` | Dart SDK、`collection`、`uuid` | Flutter、Drift、Dio、Riverpod、文件 IO |
| Data | `packages/ledger_data` | domain、drift、sqlite3、dio、path_provider | Flutter widgets |
| UI kit | `packages/ledger_ui` | Flutter、fl_chart | 业务逻辑 |
| Application | `apps/ledger_app/lib/application` | domain、data | 直接调用 Dio / Drift |
| Presentation | `apps/ledger_app/lib/presentation` | application(经 provider)、ui kit | 直接调用 repository |

### 3.3 测试目录与命令（B-25，**必须与真实布局一致**）

| 对象 | 目录 | 测试文件命名 | 命令 |
| --- | --- | --- | --- |
| `ledger_domain` | `client/packages/ledger_domain/test/` | `*_test.dart` | `cd client/packages/ledger_domain && dart test` |
| `ledger_data` | `client/packages/ledger_data/test/` | `*_test.dart` | `cd client/packages/ledger_data && flutter test` |
| `ledger_ui` | `client/packages/ledger_ui/test/` | `*_test.dart` | `cd client/packages/ledger_ui && flutter test` |
| `ledger_app` 组件/页面 | `client/apps/ledger_app/test/` | `*_test.dart` | `cd client/apps/ledger_app && flutter test` |
| `ledger_app` 端到端 | `client/apps/ledger_app/integration_test/` | `*_test.dart` | `cd client/apps/ledger_app && flutter test integration_test/<file>` |
| 后端单元/API | `backend/tests/` | `test_*.py` | `cd backend && python -m pytest -q` |
| 跨端契约 | `tests/contract/` | `test_*.py` | `cd backend && python -m pytest ../tests/contract -q` |
| 跨端 E2E（同步） | `tests/e2e/` | `test_*.py` | `cd backend && python -m pytest ../tests/e2e -q` |
| 共享夹具 | `tests/fixtures/` | `*.json` | 由两端测试读取，非测试文件本身 |

> **禁止**：
> 1. 把 Dart 测试文件交给 `pytest` 执行；
> 2. 把 Python 测试交给 `flutter test`；
> 3. 在仓库根直接 `dart test`（无 pubspec，必然失败）；
> 4. 使用 v1.0 的 `dart test packages/ledger_domain`（workspace 下路径无效）。

### 3.4 状态管理约定（Riverpod）

- Provider 分层：`RepositoryProvider` → `UseCaseProvider` → `StateNotifier/AsyncNotifier`。
- 页面只 `ref.watch` 不可变视图模型；写操作用 `ref.read(useCase).call()`。
- 禁止 widget 内构建 SQL 或 HTTP。
- 全局单例仅允许：数据库、Dio、当前会话、设置仓库。

### 3.5 路由约定（GoRouter）

- 路由前缀：`/auth/*`、`/home`、`/transactions`、`/accounts`、`/stats`、`/budget`、`/settings/*`。
- 深链：`/transactions/:id`、`/accounts/:id`、`/settings/devices`。
- Shell：Android `ScaffoldWithNavBar`（底部 5 tab + FAB），Windows `ScaffoldWithRail`。
- 守卫：`SessionGuard` 决定跳转；未登录仍可进入本地记账分支。

## 4. 后端架构

### 4.1 目录结构

```
backend/
├── app/
│   ├── main.py
│   ├── core/{config,security,errors,logging,pagination,rate_limit,request_id}.py
│   ├── models/                 # SQLAlchemy 2.0 ORM
│   ├── schemas/                # Pydantic v2 DTO
│   ├── api/
│   │   ├── deps.py
│   │   └── v1/{auth,users,devices,accounts,categories,transactions,transfers,budgets,stats,export,sync}.py
│   ├── services/
│   │   ├── auth_service.py
│   │   ├── accounting/         # validator + 与 Dart 同源的派生计算
│   │   ├── sync_service.py
│   │   ├── conflict_service.py
│   │   ├── stats_service.py
│   │   └── export_service.py
│   └── repositories/
├── alembic/                    # ← 唯一迁移目录
│   ├── env.py
│   └── versions/
├── tests/
│   ├── unit/  api/  integration/
└── pyproject.toml
```

> **B-23 修正**：删除 v1.0 的 `backend/migrations/` 占位目录；迁移目录**唯一**为 `backend/alembic/versions/`。

### 4.2 请求生命周期

1. Nginx 终止 TLS → 转发 `X-Request-ID`。
2. FastAPI 中间件：请求 ID → 结构化日志 → 限流 → 异常映射。
3. 依赖：`get_current_user`（解析 Bearer）→ `require_device`（校验 `X-Device-Id`）→ 路由。
4. Service 层：所有写在同一事务；同步写路径对目标行 `SELECT ... FOR UPDATE`。
5. 响应：`schema` 校验 → JSON；错误走统一 `ErrorResponse`。

### 4.3 服务端职责边界

| 持有 | 不持有 |
| --- | --- |
| 用户、设备、会话 | 客户端数据库文件 |
| 账务数据权威副本 | UI 状态、草稿 |
| `change_log`（增量游标来源） | 客户端 Outbox 队列内容 |
| `sync_conflicts`（冲突权威） | — |

> **关键决策（P-02 修正）**：服务端**必须**独立实现校验与派生计算（Python），因为不能信任客户端。一致性通过 `tests/fixtures/accounting/*.json` 共享夹具 + PHASE-17 跨端比对保证，而非"共用一份代码"。

## 5. 数据层与同步层

```
客户端写路径：
UI → UseCase → Domain.validate() → LedgerDatabase.transaction {
     写业务表（local_revision+1；version/sync_base_version 不变）
     写 outbox（payload=新快照，base_payload=最早基线，base_version=最早基线）
   } → UI invalidate → SyncRunner 触发

客户端同步推：
SyncRunner.push() → 取 outbox pending（FIFO，按 §3.4 折叠）→ POST /v1/sync/push
  → 服务端逐条幂等处理（同事务写业务表 + change_log + idempotency_keys）
  → 响应 results[] → 客户端：applied 删 outbox 并写回 version/sync_base_version；
                      conflict 删 outbox 并写 conflicts 镜像；rejected 置 failed_visible

客户端同步拉：
SyncRunner.pull() → GET /v1/sync/pull?cursor=<change_log.seq> → {changes[], next_cursor, has_more}
  → 本地单事务应用（本地有 pending 时保留本地，不覆盖）
  → 成功后推进 sync_state.cursor
```

**详细协议见 SYNC_PROTOCOL v2.0。**

## 6. 模块依赖矩阵（禁依赖为硬门禁）

| 模块 | 可依赖 | 明确禁止 |
| --- | --- | --- |
| `ledger_domain` | dart core, collection, uuid | flutter, drift, dio, riverpod, path_provider |
| `ledger_data` | ledger_domain, drift, sqlite3, dio, path_provider | flutter/material 组件 |
| `ledger_ui` | flutter, fl_chart | ledger_data |
| `apps/ledger_app` | 全部本地包 | — |
| `presentation` | application, ledger_ui, domain(只读模型) | ledger_data 的 DAO 直接调用 |
| `backend/app/api` | schemas, services | models 直接查询（必须走 service/repository） |
| `backend/app/services` | repositories, models | FastAPI Request 对象 |
| `backend/app/models` | core | api、schemas |

**检查方案（B-24）**：`scripts/check_deps.py` 解析各 `pubspec.yaml` 依赖与 `backend/app/**/*.py` 的 import，断言上表禁止项。CI 在 `.github/workflows/ci.yml` 的 `dependency-guard` job 中执行。

## 7. 部署拓扑

```
Internet ──HTTPS──▶ Nginx (443, TLS 1.2+, HSTS)
                      ├── /            → API (FastAPI uvicorn, 8080)
                      └── /health      → 直通
                    Docker network: ledger_net
                      ├── api        (python:3.12-slim, 非 root)
                      ├── db         (postgres:16-alpine, 持久卷 ledger_pgdata)
                      └── (可选 P1) redis
                    volumes: ledger_pgdata, ledger_certs
```

- 所有容器 `restart: unless-stopped`，`healthcheck` 必须存在。
- 数据库端口不对外暴露。
- 密钥经 `.env`（不入库）→ 容器环境变量。

## 8. 扩展点（不在 MVP 实现）

| 扩展点 | 预留方式 |
| --- | --- |
| 多币种 | 全表已含 `currency` + `currency_scale`；P2 引入 `exchange_rate_e8` |
| 家庭共享 | P2 新增 `ledgers` + `ledger_members`，当前 `user_id` 视作单用户账本 |
| 实时同步 | `SyncEngine` 抽出 `SyncTransport` 接口，P1 可加推送通道 |
| DB 加密 | `KeyProvider` 接口，P1 接 SQLCipher（PHASE-09 先验证可行性） |
| 服务端多实例 | 游标基于 DB 序列（`change_log.seq`），天然兼容横向扩展 |
| 自托管配置 | P1：`api_base_url` 可配置，但强制 HTTPS + 证书校验 |

## 9. 架构约束清单（评审用）

1. 客户端不得直连 PostgreSQL。
2. 后端 API 不得返回其他用户数据。
3. 金额任何路径不得出现 `double`。
4. 账务派生计算不得在 UI 层复制。
5. 同步写路径必须可重放（幂等）。
6. 删除必须软删除且参与同步。
7. 冲突不得静默覆盖财务字段（F 级）。
8. 新增依赖必须有审批记录。
9. **派生值（`refunded_minor`、余额、统计）不得作为冲突合并依据**。
10. **Refresh Token 并发刷新必须单飞**（SYNC §12.2）。

## 10. 待确认

- 是否引入 Redis（P1 决定）。
- `backend` 的 SQLAlchemy 同步还是异步 session（PHASE-13 决定）。
- 客户端是否引入 `freezed`（当前建议：仅 `json_serializable` + 手写 `copyWith`）。