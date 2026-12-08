# PHASE-18 发布与部署

| 字段 | 内容 |
| --- | --- |
| 阶段编号 | PHASE-18 |
| 阶段名称 | 发布与部署（Docker、HTTPS、构建与运维） |
| 阶段类型 | 运维 |
| 前置依赖 | PHASE-14、PHASE-17 |
| 当前状态 | NOT_STARTED |

---

## 0. 开卷确认（AGENTS.md §0 强制）

| # | 动作 | 完成 |
| --- | --- | --- |
| 1 | 完整阅读 `AGENTS.md` | [ ] |
| 2 | 阅读 `management/PHASE_STATUS.md`（确认 14、17 为 COMPLETED） | [ ] |
| 3 | 阅读 `management/PHASE_DEPENDENCIES.md` | [ ] |
| 4 | 阅读本提示词 §3 全部"必读文档" | [ ] |
| 5 | 阅读 `docs/ARCHITECTURE.md` §6 依赖矩阵 | [ ] |
| 6 | 填写 `management/HANDOFF_TEMPLATE.md` 第 0 节 | [ ] |

## 1. 阶段目标

1. 完成服务端容器化部署：Docker Compose + Nginx + HTTPS + 健康检查 + 备份脚本。
2. 完成客户端发布构建：Android APK/AAB、**Windows ZIP（首发）**，MSIX 列为后续扩展。
3. 产出可复现的部署文档与运维手册（从零机器部署成功为验收标准）。
4. 执行发布验收清单（TEST_PLAN §10），并完成 **D-01 的 PostgreSQL 部署前验证**。

## 2. 前置依赖

- PHASE-14 `COMPLETED`（业务 API 可用）。
- PHASE-17 `COMPLETED`（验收通过）。

## 3. 必读文档

| 文档 | 关注章节 |
| --- | --- |
| `AGENTS.md` | §0、§8 安全规范、§11 文档更新规范 |
| `management/PHASE_STATUS.md` / `management/PHASE_DEPENDENCIES.md` / `management/DECISION_LOG.md` | 全文（D-01 部署前验证、D-08 ZIP 首发） |
| `docs/ARCHITECTURE.md` | §7 部署拓扑、§8 扩展点 |
| `docs/SECURITY.md` | §4 传输安全、§6 密钥管理、§5.1 残余风险 |
| `docs/TEST_PLAN.md` | §10 发布验收清单、§9.2 兼容性 |
| `docs/DATABASE.md` | §1.3 迁移、§7.3 Windows 数据目录与迁移 |
| `docs/decisions/ADR-001-TECH-STACK.md` | §3.4 部署前验证要求 |
| `docs/OPEN_QUESTIONS.md` | Q-12（域名）、Q-18（证书固定） |

## 4. 详细执行任务

| 序号 | 任务 | 要点 |
| --- | --- | --- |
| T-18-1 | 编写 `deploy/docker/Dockerfile.api`（多阶段、非 root、健康检查） | — |
| T-18-2 | 编写 `deploy/docker/docker-compose.yml`（api + db + nginx，卷与网络） | — |
| T-18-3 | 编写 `deploy/nginx/nginx.conf`（TLS、HSTS、限流、反代、gzip、`client_max_body_size`） | — |
| T-18-4 | 编写证书获取流程（Let's Encrypt 或开发自签） | — |
| T-18-5 | 编写 `.env.example` 与生产 env 校验说明 | 不含真实密钥 |
| T-18-6 | 编写迁移执行脚本（部署时自动 `alembic upgrade head`，失败即停） | fail fast |
| T-18-7 | 编写备份脚本（`pg_dump` + 保留策略）与恢复脚本，**实测** | — |
| T-18-8 | 编写日志轮转与容器资源限制 | — |
| T-18-9 | **PostgreSQL 16 部署前验证**：支持周期/EOL、目标宿主机兼容性、运维成本（备份耗时、体积、监控、恢复演练） | **D-01 强制** |
| T-18-10 | 完成 Android 发布构建（签名、版本号、混淆策略） | AAB 商店 / APK 内部 |
| T-18-11 | 完成 **Windows ZIP** 发布构建，并记录数据目录（`%LOCALAPPDATA%\Ledger\data\`） | D-08 |
| T-18-12 | 记录 **ZIP ↔ MSIX 数据目录差异与迁移策略** | DATABASE §7.3 |
| T-18-13 | 编写发布验收清单并逐项打勾 | TEST_PLAN §10 |
| T-18-14 | 编写运维手册（部署/升级/回滚/备份/排障） | `docs/DEPLOYMENT.md`、`docs/OPERATIONS.md` |
| T-18-15 | 在干净机器上从零部署验证一次 | 记录耗时与问题 |
| T-18-16 | 发布说明中**必须**包含 MVP 残余风险声明（Windows 明文数据库、导出文件未加密） | SECURITY §5.1 |
| T-18-17 | 更新台账 | `management/*` |

## 5. 允许修改范围

- `deploy/**`、新增 `docs/DEPLOYMENT.md`、`docs/OPERATIONS.md`。
- `client/apps/ledger_app/android/**`（签名与版本）、`windows/**`（打包配置）。
- `.github/workflows/release.yml`（可选）。

## 6. 禁止修改范围

- 不得修改业务逻辑与协议。
- 不得将密钥写入镜像或仓库。
- 不得在生产开启 debug 模式或 CORS 全通配。
- 不得把 MSIX 作为首发（D-08：ZIP 首发）。

## 7. 技术约束

1. 容器以非 root 运行；数据库端口不对外。
2. HTTPS 强制（80 跳 443）；HSTS 开启。
3. 部署必须幂等（重复 `compose up` 无副作用）。
4. 迁移失败必须阻止服务启动。
5. 客户端 release 构建关闭调试日志与断言。
6. 版本号遵循语义化版本。
7. 客户端 API 基址为编译期内置的 HTTPS 地址（E-05）。

## 8. 预期交付文件

```
deploy/docker/{Dockerfile.api,docker-compose.yml,.dockerignore}
deploy/nginx/{nginx.conf,conf.d/ledger.conf}
deploy/scripts/{deploy.sh,backup.sh,restore.sh,migrate.sh,healthcheck.sh}
deploy/env/.env.example
docs/DEPLOYMENT.md
docs/OPERATIONS.md
docs/releases/v1.0.0-notes.md        # 含残余风险声明
.github/workflows/release.yml         # 可选
```

## 9. 验收标准

1. `docker compose up -d` 后 `https://<host>/api/v1/health` 返回 ok。
2. TLS 证书有效、HSTS 头存在、HTTP 自动跳转。
3. 迁移在容器启动时自动执行且可回滚。
4. 备份脚本产出可恢复文件，恢复演练成功。
5. Android 发布包可安装并完成 登录 + 记账 + 同步。
6. **Windows ZIP 包**可解压运行并完成同样流程；数据位于 `%LOCALAPPDATA%\Ledger\data\`。
7. 干净机器从零部署成功（记录耗时）。
8. 运维手册可被第三方照做成功。
9. 发布验收清单全部打勾。
10. **PostgreSQL 部署前验证报告完成**（D-01）。
11. 发布说明包含残余风险声明。

## 10. 测试要求

```bash
docker compose -f deploy/docker/docker-compose.yml up -d
curl -k https://localhost/api/v1/health
bash deploy/scripts/backup.sh && bash deploy/scripts/restore.sh
cd client/apps/ledger_app && flutter build apk --release
cd client/apps/ledger_app && flutter build windows --release
```

附命令输出与关键截图。

## 11. 人工确认事项

1. D-08 Windows 分发形态（ZIP 首发已定）。
2. 域名与证书来源（Q-12）。
3. 是否开启自动部署（建议初期手动）。
4. 发布说明中的残余风险表述是否可接受。

## 12. 失败处理要求

- 若证书无法获取：使用自签证书完成部署验证，并记录生产证书获取步骤。
- 若客户端签名缺失：生成临时签名用于验证，明确生产签名需人工提供。
- 若部署失败：保留现场日志，回滚到上一版本，记录根因。
- 若 PostgreSQL 验证不通过：**不得发布**，按 ADR-001 反向选择条件重开评审。

## 13. 阶段完成条件

1. §9 全部满足。
2. `docs/DEPLOYMENT.md` 与 `docs/OPERATIONS.md` 完成。
3. 发布验收清单签署；PostgreSQL 验证报告归档。
4. PHASE_STATUS 更新，项目进入 v1.0 维护期。

## 14. 下一阶段交接要求

- 本项目阶段规划的终点；后续 P1/P2/P3 需求必须新开阶段并走 ADR。
- 交接单需包含：部署拓扑、密钥管理清单、备份策略、已知运维风险、回滚手册、**残余风险清单**。
