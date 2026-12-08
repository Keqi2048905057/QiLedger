# PHASE-13 后端基座与认证

| 字段 | 内容 |
| --- | --- |
| 阶段编号 | PHASE-13 |
| 阶段名称 | 后端基座（FastAPI + DB + Alembic）与认证授权 |
| 阶段类型 | 代码 |
| 前置依赖 | PHASE-02、PHASE-04、PHASE-06 COMPLETED |

---

## 1. 阶段目标

1. 建立可运行的后端服务：配置、日志、错误模型、数据库连接、Alembic 迁移。
2. 实现完整认证授权：注册、登录、刷新（旋转）、登出、设备管理、会话撤销。
3. **不实现业务账务 API**（PHASE-14）。

## 2. 前置依赖

- PHASE-02 `COMPLETED`（后端架构）。
- PHASE-04 `COMPLETED`（API 契约与错误码）。
- PHASE-06 `COMPLETED`（backend 骨架）。
- ADR-001 已决（数据库类型）。

## 3. 必读文档

- `docs/API_SPEC.md` §1 通用约定、§2 认证、§6 限流。
- `docs/SECURITY.md` §2 认证、§3 授权、§6 密钥。
- `docs/DATABASE.md` §3.1-§3.3、§3.12。
- `docs/ARCHITECTURE.md` §4 后端架构。
- `docs/TEST_PLAN.md` §6 API 契约测试。

## 4. 详细执行任务

| 序号 | 任务 | 要点 |
| --- | --- | --- |
| T-13-1 | 配置 `Settings`（pydantic-settings），全部来自环境变量 | 启动时校验必填 |
| T-13-2 | 实现结构化日志（request_id、耗时、状态码），脱敏 | SECURITY §7 |
| T-13-3 | 实现统一错误模型与异常处理器（`ErrorResponse`） | 错误码表 |
| T-13-4 | 配置 SQLAlchemy 2.0 引擎与 session（async 或 sync，评审决定） | 连接池参数 |
| T-13-5 | 编写 models：users、devices、refresh_sessions、audit_logs | 与 DATABASE 一致 |
| T-13-6 | 配置 Alembic 并生成初始迁移（含索引与约束） | downgrade 可执行 |
| T-13-7 | 实现密码哈希（Argon2id）与强度校验 | SECURITY §2.1 |
| T-13-8 | 实现 JWT 签发/验证（access 15min，含 sid/dev/jti） | |
| T-13-9 | 实现 Refresh Token：随机串 + SHA-256 存库 + 旋转 + 重放检测 | 整链撤销 |
| T-13-10 | 实现 `get_current_user`、`require_device` 依赖 | 校验 X-Device-Id |
| T-13-11 | 实现注册/登录/刷新/登出/me/更新 me | API_SPEC §2 |
| T-13-12 | 实现设备列表与设备踢出 | |
| T-13-13 | 实现限流中间件（进程内滑动窗口） | API_SPEC §6 |
| T-13-14 | 实现审计日志写入（登录/登出/注册/失败） | 不含敏感字段 |
| T-13-15 | 编写单元与 API 测试（认证全流程 + 安全用例 SEC-01/02/03/04/05） | |
| T-13-16 | 提供 docker-compose 开发用的 postgres 服务（不部署） | deploy/docker |

## 5. 允许修改范围

- `backend/**`、`deploy/docker/docker-compose.dev.yml`、`.env.example`。
- `tests/contract/`（认证部分）。
- `management/*`。

## 6. 禁止修改范围

- 不得实现 accounts/categories/transactions/transfers/budgets/sync 业务端点（PHASE-14/15）。
- 不得修改 API_SPEC 的认证契约（如需变更走 PHASE-04 修订）。
- 不得在代码中硬编码密钥。
- 不得引入 Redis（P1 决定）。

## 7. 技术约束

1. 所有密钥来自环境变量；启动时缺失即失败退出。
2. 密码 Argon2id；Refresh 只存哈希。
3. 所有响应遵循统一包裹 `{data, meta}` 与 `{error}`。
4. 跨用户访问统一 404。
5. 数据库连接串不得写入日志。
6. 迁移必须可在空库执行，并支持 downgrade。

## 8. 预期交付文件

```
backend/app/
  main.py
  core/{config.py,security.py,errors.py,logging.py,rate_limit.py,request_id.py}
  models/{user.py,device.py,refresh_session.py,audit_log.py,base.py}
  schemas/{auth.py,user.py,common.py}
  api/deps.py
  api/v1/{auth.py,users.py,devices.py,health.py}
  services/{auth_service.py,audit_service.py}
  repositories/{user_repo.py,session_repo.py,device_repo.py}
backend/alembic/versions/0001_initial.py
backend/tests/{test_auth.py,test_security.py,test_migrations.py}
deploy/docker/docker-compose.dev.yml
```

## 9. 验收标准

1. `uvicorn app.main:app` 启动；`GET /health` 返回 ok；`/health/ready` 检查 DB。
2. 注册 → 登录 → 刷新（令牌旋转）→ 登出 全流程通过。
3. 重放已作废 Refresh → 401 且整链撤销。
4. 密码强度不足返回 400 并说明规则。
5. 登录 11 次/分钟 → 429。
6. 跨用户访问返回 404（SEC-01）。
7. 篡改 JWT → 401（SEC-02）。
8. 日志中不含密码、令牌、金额（SEC-11）。
9. `alembic upgrade head && downgrade base && upgrade head` 成功。
10. 测试覆盖率 services/core ≥ 85%。

## 10. 测试要求

```bash
cd backend
python -m pytest -q --cov=app --cov-report=term-missing
alembic upgrade head && alembic downgrade base && alembic upgrade head
uvicorn app.main:app --port 8000   # 冒烟
curl http://localhost:8000/health
```

## 11. 人工确认事项

1. SQLAlchemy async 还是 sync（建议 async）。
2. JWT 算法（HS256 vs EdDSA）。
3. 是否引入 Redis（建议 P1）。
4. 本机 Docker 是否可用（T-02）。

## 12. 失败处理要求

- 若本机无 Docker/PostgreSQL：使用 SQLite 仅跑单元测试，集成测试标记 BLOCKED 并说明；不得声称通过。
- 若迁移冲突：删除本地迁移重建（开发期允许），并在交接单记录。
- 若出现安全用例失败：优先修实现，不得放宽测试。

## 13. 阶段完成条件

1. 第 9 节全部满足。
2. 测试输出与覆盖率已附。
3. PHASE_STATUS 更新。

## 14. 下一阶段交接要求

- 交接单需提供：端点清单、错误码实现情况、令牌流转说明、测试认证用例覆盖情况。
- PHASE-14 复用 `get_current_user` 与统一错误模型。