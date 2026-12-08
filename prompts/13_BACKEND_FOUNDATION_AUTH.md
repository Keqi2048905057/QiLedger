# PHASE-13 后端基座与认证

| 字段 | 内容 |
| --- | --- |
| 阶段编号 | PHASE-13 |
| 阶段名称 | 后端基座（FastAPI + PostgreSQL + Alembic）与认证授权、设备管理 API |
| 阶段类型 | 代码 |
| 前置依赖 | PHASE-02、PHASE-04、PHASE-06 COMPLETED |
| 当前状态 | NOT_STARTED |

---

## 0. 开卷确认（AGENTS.md §0 强制）

| # | 动作 | 完成 |
| --- | --- | --- |
| 1 | 完整阅读 `AGENTS.md` | [ ] |
| 2 | 阅读 `management/PHASE_STATUS.md`（确认 02、04、06 为 COMPLETED） | [ ] |
| 3 | 阅读 `management/PHASE_DEPENDENCIES.md` | [ ] |
| 4 | 阅读本提示词 §3 全部"必读文档" | [ ] |
| 5 | 阅读 `docs/ARCHITECTURE.md` §6 依赖矩阵 | [ ] |
| 6 | 填写 `management/HANDOFF_TEMPLATE.md` 第 0 节 | [ ] |

## 1. 阶段目标

1. 建立可运行的后端服务：配置、日志、错误模型、PostgreSQL 连接、Alembic 迁移（目录唯一 `backend/alembic/`）。
2. 实现完整认证授权：注册、登录、刷新（旋转 + 并发单飞）、登出、**设备列表与远程移除**、会话撤销。
3. **不实现业务账务 API**（PHASE-14）。

## 2. 前置依赖

- PHASE-02 `COMPLETED`（后端架构）。
- PHASE-04 `COMPLETED`（API 契约与错误码）。
- PHASE-06 `COMPLETED`（backend 骨架 + 依赖审批）。
- ADR-001 已 Accepted（PostgreSQL 16）。

## 3. 必读文档

| 文档 | 关注章节 |
| --- | --- |
| `AGENTS.md` | §0、§8 安全规范、§9 测试规范 |
| `management/PHASE_STATUS.md` / `management/PHASE_DEPENDENCIES.md` / `management/DECISION_LOG.md` | 全文（DL-08 设备管理归属、DL-11 邮箱不验证） |
| `docs/API_SPEC.md` | §1 通用约定（含 §1.3 错误码全表）、§2 认证、**§2.7/§2.8 设备 API**、§5 健康、§6 限流 |
| `docs/SECURITY.md` | §2 认证（含 §2.2 并发刷新）、§3 授权、§5 本地安全、§6 密钥、§11 安全测试 |
| `docs/DATABASE.md` | §3.1–§3.3、§3.11、§3.12、§1.3 迁移 |
| `docs/ARCHITECTURE.md` | §4 后端架构、§4.1 目录 |
| `docs/PRD.md` | FR-10（§FR-10-8/10-9 设备管理）、FR-14（匿名合并的服务端配合） |
| `docs/TEST_PLAN.md` | §6 API 契约、§12 命令 |

## 4. 详细执行任务

| 序号 | 任务 | 要点 |
| --- | --- | --- |
| T-13-1 | 配置 `Settings`（`pydantic-settings`），全部来自环境变量 | 启动时校验必填 |
| T-13-2 | 实现结构化日志（request_id、耗时、状态码），脱敏 | SECURITY §7 |
| T-13-3 | 实现统一错误模型与异常处理器（`ErrorResponse`） | **覆盖 API_SPEC §1.3 全部错误码** |
| T-13-4 | 配置 SQLAlchemy 2.0 引擎与 session（连接池参数） | 评审 async/sync |
| T-13-5 | 编写 models：`users`、`devices`、`refresh_sessions`、`audit_logs`、`idempotency_keys` | 与 DATABASE 逐字段一致 |
| T-13-6 | 配置 Alembic（`backend/alembic/`）并生成初始迁移（含索引、部分索引、`server_updated_at` 默认值） | `downgrade` 可执行 |
| T-13-7 | 实现密码哈希（Argon2id）与强度校验 | SECURITY §2.1；**邮箱仅格式校验，不发验证邮件** |
| T-13-8 | 实现 JWT 签发/验证（access 15min，含 `sub`/`sid`/`dev`/`jti`/`typ`） | — |
| T-13-9 | 实现 Refresh Token：随机串 + SHA-256 存库 + 旋转 + 重放检测 | 整链撤销 |
| T-13-10 | 实现**并发刷新单飞**（同一 `sid` 的并发刷新串行化，返回同一新令牌） | SECURITY TK-01~TK-03 |
| T-13-11 | 实现 `get_current_user`、`require_device` 依赖 | 校验 `X-Device-Id` 与 body 一致（`DEVICE_MISMATCH`） |
| T-13-12 | 实现注册/登录/刷新/登出/me/更新 me | API_SPEC §2.1–§2.6 |
| T-13-13 | 实现 **`GET /devices`**（列表，含 `is_current`） | API_SPEC §2.7；DL-08 |
| T-13-14 | 实现 **`DELETE /devices/{device_id}`**（撤销该设备全部会话） | API_SPEC §2.8；撤销后请求 403 |
| T-13-15 | 实现限流中间件（进程内滑动窗口） | API_SPEC §6 |
| T-13-16 | 实现审计日志写入（登录/登出/注册/设备移除/失败） | 不含敏感字段 |
| T-13-17 | 提供 `docker-compose.dev.yml`（postgres，仅开发） | `deploy/docker/` |
| T-13-18 | 编写单元与 API 测试（认证全流程 + SEC-01/02/03/04/05/**13/15**） | 含设备移除 |
| T-13-19 | 更新台账 | `management/*` |

## 5. 允许修改范围

- `backend/**`（`app/`、`alembic/`、`tests/`）。
- `deploy/docker/docker-compose.dev.yml`、`.env.example`。
- `tests/contract/`（认证与设备部分）。
- `management/*`。

## 6. 禁止修改范围

- 不得实现 accounts/categories/transactions/transfers/budgets/stats/sync 业务端点（PHASE-14/15）。
- 不得修改 API_SPEC 的认证契约（变更走 PHASE-04 修订）。
- 不得硬编码密钥；不得把连接串写入日志。
- 不得引入 Redis（P1 决定）。
- 不得新建 `backend/migrations/`。

## 7. 技术约束

1. 所有密钥来自环境变量；缺失即启动失败。
2. 密码 Argon2id；Refresh 只存哈希。
3. 所有响应遵循 `{data, meta}` 与 `{error}`。
4. 跨用户访问统一 404。
5. 迁移必须可在空库执行并支持 `downgrade`。
6. `users.time_zone` 是服务端时区真值源，`PATCH /users/me` 修改它。
7. MVP 不验证邮箱（E-06）。

## 8. 预期交付文件

```
backend/app/
  main.py
  core/{config,security,errors,logging,rate_limit,request_id,pagination}.py
  models/{base,user,device,refresh_session,audit_log,idempotency_key}.py
  schemas/{auth,user,device,common}.py
  api/deps.py
  api/v1/{auth,users,devices,health}.py
  services/{auth_service,audit_service,device_service}.py
  repositories/{user_repo,session_repo,device_repo,idempotency_repo}.py
backend/alembic/{env.py,versions/0001_initial.py}
backend/tests/{unit,api,integration}/
  test_auth.py  test_devices.py  test_security.py  test_migrations.py  test_concurrent_refresh.py
deploy/docker/docker-compose.dev.yml
```

## 9. 验收标准

1. `uvicorn app.main:app` 启动；`GET /health` 返回 ok；`/health/ready` 检查 DB。
2. 注册 → 登录 → 刷新（令牌旋转）→ 登出 全流程通过。
3. 重放已作废 Refresh → 401 且整链撤销。
4. **并发 10 个 401 只触发 1 次刷新**（SEC-15）。
5. 密码强度不足返回 400 并说明规则；邮箱格式非法被拒且**不发送邮件**。
6. 登录 11 次/分钟 → 429。
7. 跨用户访问返回 404（SEC-01）；篡改 JWT → 401（SEC-02）。
8. **设备列表**返回 `is_current` 正确；**远程移除**后该设备请求 403 `DEVICE_REVOKED`（SEC-13）。
9. 日志中不含密码、令牌、金额（SEC-11）。
10. `alembic upgrade head && downgrade base && upgrade head` 成功；`backend/migrations/` 不存在。
11. 测试覆盖率 `services`/`core` ≥ 85%。

## 10. 测试要求

```bash
cd backend
python -m pytest -q --cov=app --cov-report=term-missing
python -m pytest tests/api/test_devices.py -q
python -m pytest tests/api/test_concurrent_refresh.py -q
alembic upgrade head && alembic downgrade base && alembic upgrade head
uvicorn app.main:app --port 8000   # 冒烟
curl http://localhost:8000/health
```

## 11. 人工确认事项

1. SQLAlchemy async 还是 sync（建议 async）。
2. JWT 算法（HS256 vs EdDSA）。
3. 是否引入 Redis（建议 P1）。
4. 本机 Docker 是否可用（T-02）。
5. 证书固定（Q-18）。

## 12. 失败处理要求

- 若本机无 Docker/PostgreSQL：使用 SQLite 仅跑单元测试，集成测试标记 `BLOCKED` 并说明；**不得声称通过**。
- 若迁移冲突：删除本地迁移重建（开发期允许），并在交接单记录。
- 若安全用例失败：优先修实现，不得放宽测试。

## 13. 阶段完成条件

1. §9 全部满足。
2. 测试输出与覆盖率已附。
3. 迁移目录唯一性已验证。
4. PHASE_STATUS 更新。

## 14. 下一阶段交接要求

- 交接单需提供：端点清单、错误码实现情况、令牌流转说明（含并发刷新）、**设备 API 与撤销语义**、测试覆盖情况。
- PHASE-14 复用 `get_current_user` 与统一错误模型；PHASE-15 复用设备撤销与冲突归属。
