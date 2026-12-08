# Ledger 系统架构设计（ARCHITECTURE）

| 项目 | 内容 |
| --- | --- |
| 版本 | v1.0（初稿，待 PHASE-02 评审） |
| 输入 | PROJECT_PLAN §10、PRD、ADR-001 |
| 输出 | 客户端/后端模块边界、依赖规则、数据流、部署拓扑、扩展点 |

---

## 1. 架构原则

| ID | 原则 | 落地方式 |
| --- | --- | --- |
| P-01 | 离线优先（Offline-first） | 读永远先读本地；写先落本地事务；网络只负责副本传输 |
| P-02 | 单一职责的业务核心 | 账务计算逻辑只在 `ledger_domain` 一处实现，双端与后端不得各写一份 |
| P-03 | 依赖方向向内 | presentation → application → domain；data 实现 domain 定义的接口 |
| P-04 | 端间不共享存储 | 手机与 PC 各自 SQLite；云端云数据库只经 API 访问 |
| P-05 | 可测试优先 | 账务引擎为纯 Dart 函数，无 IO、无 Flutter、无全局状态 |
| P-06 | 显式优于隐式 | Schema 变更走迁移，契约变更走 OpenAPI + ADR |
| P-07 | 最小依赖 | 新增依赖必须说明解决了哪个已证实问题 |

## 2. 系统总览

```
┌──────────────────────── Android (Flutter) ────────────────────────┐   ┌──────────────── Windows (Flutter) ─────────────────┐
│ Presentation  pages/widgets(adaptive)                              │   │ 同一套 presentation，Windows 适配布局               │
│ Application   usecases                                             │   │ 同一套 application                                  │
│ Domain        ledger_domain（纯 Dart，共享 package）                 │   │ 同一套 domain                                       │
│ Data          repository impl / drift dao / outbox / api client     │   │ 同一套 data                                          │
│ Platform      KeyStore, file picker, 通知                           │   │ DPAPI, file picker                                  │
└───────────────┬────────────────────────────────────────────────────┘   └──────────────┬───────────────────────────────┘
                │                                     HTTPS / JSON
                └───────────────────────────┬─────────────────────────┘
                                            ▼
┌──────────────────────────── Backend (FastAPI, 单进程可横向扩展) ───────────────────────────┐
│ Edge      Nginx（TLS 终止、限速、静态）                                                       │
│ API       routers/ (auth, accounts, categories, transactions, transfers, budgets, sync)     │
│ Cross     deps/ (get_current_user, rate_limit, db session, idempotency guard)               │
│ Service   services/ (accounting_service, sync_service, conflict_service, auth_service)     │
│ Data      models/ (SQLAlchemy), repositories/, audit/                                        │
│ Infra     PostgreSQL 16, Redis(可选, P1 限流/缓存), Alembic 迁移                              │
└─────────────────────────────────────────────────────────────────────────────────────────────┘
```

> `Redis` 标注为 **P1 可选**，MVP 限流使用进程内令牌桶即可，避免引入额外依赖（原则 P-07）。

## 3. 客户端架构

### 3.1 包结构（Flutter monorepo，pub workspace）

```
client/
├── apps/
│   └── ledger_app/           # 唯一可运行应用（android + windows 两个 target）
│       ├── lib/main.dart
│       ├── lib/app.dart
│       ├── lib/di/           # Riverpod provider 组合根
│       ├── lib/router/       # GoRouter 定义
│       ├── lib/presentation/ # pages / widgets / adaptive / theme
│       ├── lib/application/  # usecases（组合 repo + domain）
│       ├── lib/data/         # repository impl / api client / local db wiring
│       ├── lib/platform/     # android/ windows/ 平台桥接
│       ├── android/ windows/
│       └── test/ integration_test/
└── packages/
    ├── ledger_domain/        # 纯 Dart：实体、值对象、账务引擎、校验、错误类型（零 Flutter 依赖）
    ├── ledger_data/          # Drift schema/DAO、Repository 实现、Outbox、SyncEngine、Dio client
    └── ledger_ui/            # 设计令牌、通用组件、图表封装（无业务）
```

**分层职责**

| 层 | 位置 | 允许依赖 | 禁止 |
| --- | --- | --- | --- |
| Domain | `packages/ledger_domain` | Dart SDK、`collection`、`uuid` | Flutter、Drift、Dio、Riverpod、文件 IO |
| Data | `packages/ledger_data` | domain、drift、sqlite3、dio、path_provider | Flutter widgets |
| UI kit | `packages/ledger_ui` | Flutter、fl_chart | domain 以外的业务逻辑 |
| Application | `apps/ledger_app/lib/application` | domain、data | 直接调用 Dio / Drift |
| Presentation | `apps/ledger_app/lib/presentation` | application(经 provider)、ui kit | 直接调用 repository |

### 3.2 状态管理约定（Riverpod）

- Provider 分层：`RepositoryProvider`（数据源）→ `UseCaseProvider`（动作）→ `StateNotifier/AsyncNotifier`（页面状态）。
- 页面 widget 只 `ref.watch` 不可变视图模型；写操作通过 `ref.read(useCase).call()`。
- 禁止在 widget 中构建 SQL 或 HTTP。
- 全局单例仅允许：数据库、Dio、当前会话、设置仓库。

### 3.3 路由约定（GoRouter）

- 路由前缀：`/auth/*`、`/home`、`/transactions`、`/accounts`、`/stats`、`/budget`、`/settings/*`。
- 深链：`/transactions/:id`、`/accounts/:id`。
- Shell 路由：Android `ScaffoldWithNavBar`（底部 5 tab），Windows `ScaffoldWithRail`（NavigationRail）。
- 守卫：`redirect` 依据 `SessionGuard` 决定是否跳登录；未登录时仍可进入本地记账分支（`/local/*` 复用同一路由，仅同步设置处引导登录）。

## 4. 后端架构

### 4.1 目录结构

```
backend/
├── app/
│   ├── main.py                 # FastAPI 实例、中间件、异常处理器
│   ├── core/
│   │   ├── config.py           # Pydantic Settings，全部来自环境变量
│   │   ├── security.py         # Argon2id、JWT 签发与校验、令牌哈希
│   │   ├── errors.py           # 统一错误模型与错误码
│   │   ├── logging.py          # 结构化日志，脱敏
│   │   └── pagination.py
│   ├── models/                 # SQLAlchemy 2.0 ORM
│   ├── schemas/                # Pydantic v2 DTO
│   ├── api/
│   │   ├── deps.py             # get_db, get_current_user, require_device
│   │   └── v1/ (auth, accounts, categories, transactions, transfers, budgets, sync, devices, export)
│   ├── services/
│   │   ├── auth_service.py
│   │   ├── accounting_service.py
│   │   ├── sync_service.py
│   │   ├── conflict_service.py
│   │   └── export_service.py
│   └── repositories/
├── alembic/
├── tests/
│   ├── unit/  api/  integration/
└── pyproject.toml
```

### 4.2 请求生命周期

1. Nginx 终止 TLS → 转发 `X-Request-ID`。
2. FastAPI 中间件：请求 ID 注入 → 结构化日志 → 限流 → 异常映射。
3. 依赖：`get_current_user`（解析 Bearer，校验令牌类型与过期）→ 业务路由。
4. Service 层：所有 DB 写入在显式事务中；跨表更新加 `FOR UPDATE`（仅同步写入路径）。
5. 响应：`schema` 校验 → JSON；错误走统一 `ErrorResponse`。

### 4.3 服务端职责边界

| 持有哪些 | 不持有哪些 |
| --- | --- |
| 用户、设备、会话 | 客户端数据库文件 |
| 账务数据权威副本 | UI 状态、草稿 |
| 变更日志 `change_log` | 客户端的 Outbox 队列内容（仅接收其内容） |
| 冲突记录 `sync_conflicts` | 业务计算的唯一实现（金额计算同样在 domain，服务端做校验与汇总） |

> **关键决策**：服务端不做"独立的余额计算引擎"，余额校验使用与客户端同源的规则（`ACCOUNTING_RULES.md`），服务端只做**校验、汇总、存储**。避免两端算法漂移。服务端在 `services/accounting_service.py` 中实现**校验规则**（如退款不超额、转账账户不同、金额 > 0），数值计算以存储的金额字段与 SQL 聚合完成。

## 5. 数据层与同步层

```
客户端写路径：
UI → UseCase → Domain.validate() → LedgerDatabase.transaction {
     insert/update 业务表（version+1, updated_at=now）
     insert outbox(op=upsert|delete, entity, entity_id, payload_json, client_op_id)
   } → UI invalidate → 后台 SyncRunner 触发

客户端同步推：
SyncRunner.push() → 取 outbox 前 N 条（FIFO）→ POST /v1/sync/push {device_id, ops[]}
  → 服务端逐条幂等处理 → 返回 {results[], conflicts[], server_seq_max}
  → 客户端：成功项删除 outbox；冲突项移入 conflicts 表并标记

客户端同步拉：
SyncRunner.pull() → GET /v1/sync/pull?cursor=<server_seq> → {changes[], next_cursor, has_more}
  → 在本地事务中应用变更（幂等：按 entity_id + version）
  → 更新 sync_state.cursor
```

**详细协议见 SYNC_PROTOCOL.md。**

## 6. 模块依赖矩阵（禁依赖为硬门禁）

| 模块 | 可依赖 | 明确禁止 |
| --- | --- | --- |
| `ledger_domain` | dart core, collection | flutter, drift, dio, riverpod, path_provider |
| `ledger_data` | ledger_domain, drift, sqlite3, dio, path_provider | flutter/material 组件 |
| `ledger_ui` | flutter, fl_chart | ledger_data |
| `apps/ledger_app` | 全部 | — |
| `presentation` | application, ledger_ui, domain(只读模型) | ledger_data 的 DAO 直接调用 |
| `backend/app/api` | schemas, services | models 直接查询（必须走 service/repository） |
| `backend/app/services` | repositories, models | FastAPI Request 对象 |
| `backend/app/models` | core | api、schemas |

PHASE-06 必须在 CI 中加入 `dependency_guard` 检查（例如 `dart pub deps --style=compact` + 脚本断言，或 `pytest` 扫描 `import`）。

## 7. 部署拓扑

```
Internet ──HTTPS──▶ Nginx (443, TLS 1.2+, HSTS)
                      ├── /            → API (FastAPI uvicorn, 8080)
                      └── /health      → 直通
                    Docker network: ledger_net
                      ├── api        (python:3.12-slim, 非 root)
                      ├── db         (postgres:16-alpine, 持久卷 ledger_pgdata)
                      └── (可选 P1) redis
                    volumes: ledger_pgdata, ledger_certs(let's encrypt / 自签开发证书)
```

- 所有容器 `restart: unless-stopped`，`healthcheck` 必须具备。
- 数据库端口不对外暴露（仅内网）。
- 密钥经 `.env`（不入库）→ 容器环境变量。

## 8. 扩展点（为后续阶段预留，不在 MVP 实现）

| 扩展点 | 预留方式 |
| --- | --- |
| 多币种 | `accounts.currency` / `transactions.currency` / `exchange_rate_minor`（P2 引入，字段名先定） |
| 家庭共享 | `ledgers` 表 + `ledger_members`（P2），当前 `user_id` 视作单用户 `ledger` |
| 多端实时（WebSocket） | `sync_service` 抽离为 `SyncTransport` 接口，P1 可加 push 通道 |
| 数据库加密 | `KeyProvider` 接口，P1 接 SQLCipher |
| 服务端多实例 | 变更游标基于 DB 序列，天然兼容横向扩展 |

## 9. 架构约束清单（评审用）

1. 客户端不得直连 PostgreSQL / 直接访问云数据库文件。
2. 后端 API 不得向客户端返回其他用户数据（所有查询强制 `user_id` 过滤）。
3. 金额任何路径不得出现 `double`。
4. 账务计算不得在 UI 层复制实现。
5. 同步写路径必须能重放（幂等）。
6. 删除必须软删除且参与同步。
7. 冲突不得静默覆盖金额字段。
8. 新增依赖必须有理由与 ADR/评审记录。

## 10. 待确认

- 是否需要 Redis（P1 决定）。
- 后端是否引入 `pydantic-settings` + `pydantic v2`（建议是）。
- 客户端是否引入 `freezed`/`json_serializable`（建议仅 `json_serializable` + `copyWith` 手写，避免过多 codegen）。