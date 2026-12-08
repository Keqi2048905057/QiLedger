# PHASE-18 发布与部署

| 字段 | 内容 |
| --- | --- |
| 阶段编号 | PHASE-18 |
| 阶段名称 | 发布与部署（Docker、HTTPS、构建与运维） |
| 阶段类型 | 运维 |
| 前置依赖 | PHASE-14、PHASE-17 COMPLETED |

---

## 1. 阶段目标

1. 完成服务端容器化部署：Docker Compose + Nginx + HTTPS + 健康检查 + 备份脚本。
2. 完成客户端发布构建：Android APK/AAB、Windows 安装包或绿色包。
3. 产出可复现的部署文档与运维手册（从零机器部署成功为验收标准）。
4. 执行发布验收清单（TEST_PLAN §10）。

## 2. 前置依赖

- PHASE-14 `COMPLETED`（业务 API 可用）。
- PHASE-17 `COMPLETED`（验收通过）。

## 3. 必读文档

- `docs/ARCHITECTURE.md` §7 部署拓扑。
- `docs/SECURITY.md` §4 传输安全、§6 密钥管理。
- `docs/TEST_PLAN.md` §10 发布验收清单。
- `docs/OPEN_QUESTIONS.md` Q-05（Windows 分发形态）。

## 4. 详细执行任务

| 序号 | 任务 | 要点 |
| --- | --- | --- |
| T-18-1 | 编写 `deploy/docker/Dockerfile.api`（多阶段、非 root、健康检查） | |
| T-18-2 | 编写 `deploy/docker/docker-compose.yml`（api + db + nginx，卷与网络） | |
| T-18-3 | 编写 `deploy/nginx/nginx.conf`（TLS、HSTS、限流、反代、gzip） | |
| T-18-4 | 编写证书获取流程（Let's Encrypt 或开发自签） | |
| T-18-5 | 编写 `.env.example` 与生产 env 校验说明 | 不含真实密钥 |
| T-18-6 | 编写数据库迁移执行脚本（部署时自动 upgrade） | 失败即停 |
| T-18-7 | 编写备份脚本（pg_dump + 保留策略）与恢复脚本 | 实测 |
| T-18-8 | 编写日志轮转与容器资源限制 | |
| T-18-9 | 完成 Android 发布构建（签名、版本号、混淆策略） | Q-05 结论 |
| T-18-10 | 完成 Windows 发布构建（MSIX 或 ZIP） | Q-05 |
| T-18-11 | 编写发布验收清单并逐项打勾 | TEST_PLAN §10 |
| T-18-12 | 编写运维手册（部署/升级/回滚/备份/排障） | `docs/DEPLOYMENT.md` |
| T-18-13 | 在干净机器上从零部署验证一次 | 记录耗时与问题 |

## 5. 允许修改范围

- `deploy/**`、新增 `docs/DEPLOYMENT.md`、`docs/OPERATIONS.md`。
- `client/apps/ledger_app/android/**`（签名与版本）、`windows/**`（打包配置）。
- `.github/workflows/release.yml`（如使用）。

## 6. 禁止修改范围

- 不得修改业务逻辑与协议。
- 不得将密钥写入镜像或仓库。
- 不得在生产开启 debug 模式或 CORS 全通配。

## 7. 技术约束

1. 容器以非 root 运行；数据库端口不对外。
2. HTTPS 强制（80 跳 443）；HSTS 开启。
3. 部署必须幂等（重复执行 compose up 不产生副作用）。
4. 迁移失败必须阻止服务启动（fail fast）。
5. 客户端 release 构建关闭调试日志与断言。
6. 版本号遵循语义化版本。

## 8. 预期交付文件

```
deploy/docker/{Dockerfile.api,docker-compose.yml,.dockerignore}
deploy/nginx/{nginx.conf,conf.d/ledger.conf}
deploy/scripts/{deploy.sh,backup.sh,restore.sh,migrate.sh,healthcheck.sh}
deploy/env/.env.example
docs/DEPLOYMENT.md
docs/OPERATIONS.md
.github/workflows/release.yml (可选)
```

## 9. 验收标准

1. `docker compose up -d` 后 `https://<host>/api/v1/health` 返回 ok。
2. TLS 证书有效、HSTS 头存在、HTTP 自动跳转。
3. 迁移在容器启动时自动执行且可回滚。
4. 备份脚本产出可恢复文件，恢复演练成功。
5. Android 发布包可安装并完成登录 + 记账 + 同步。
6. Windows 发布包可安装/运行并完成同样流程。
7. 干净机器从零部署成功（记录耗时）。
8. 运维手册步骤可被第三方照着执行成功。
9. 发布验收清单全部打勾。

## 10. 测试要求

```bash
docker compose -f deploy/docker/docker-compose.yml up -d
curl -k https://localhost/api/v1/health
bash deploy/scripts/backup.sh && bash deploy/scripts/restore.sh
flutter build apk --release
flutter build windows --release
```

附命令输出与关键截图。

## 11. 人工确认事项

1. Q-05 Windows 分发形态最终选择。
2. 域名与证书来源。
3. 是否开启自动部署（建议初期手动）。

## 12. 失败处理要求

- 若证书无法获取：使用自签证书完成部署验证，并记录生产证书获取步骤。
- 若客户端签名缺失：生成临时签名用于验证，明确生产签名需人工提供。
- 若部署失败：保留现场日志，回滚到上一版本，记录根因。

## 13. 阶段完成条件

1. 第 9 节全部满足。
2. `docs/DEPLOYMENT.md` 与 `docs/OPERATIONS.md` 完成。
3. 发布验收清单签署。
4. PHASE_STATUS 更新，项目进入 v1.0 维护期。

## 14. 下一阶段交接要求

- 本项目阶段规划的终点；后续 P1/P2/P3 需求必须新开阶段并走 ADR。
- 交接单需包含：部署拓扑、密钥管理清单、备份策略、已知运维风险、回滚手册。