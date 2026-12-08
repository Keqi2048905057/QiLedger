# PHASE-06 工程脚手架

| 字段 | 内容 |
| --- | --- |
| 阶段编号 | PHASE-06 |
| 阶段名称 | 工程脚手架（monorepo + CI 基线） |
| 阶段类型 | 代码 |
| 前置依赖 | PHASE-02、PHASE-04 COMPLETED |
| 当前状态 | NOT_STARTED |

---

## 0. 开卷确认（AGENTS.md §0 强制）

| # | 动作 | 完成 |
| --- | --- | --- |
| 1 | 完整阅读 `AGENTS.md` | [ ] |
| 2 | 阅读 `management/PHASE_STATUS.md`（确认 02、04 为 COMPLETED） | [ ] |
| 3 | 阅读 `management/PHASE_DEPENDENCIES.md` | [ ] |
| 4 | 阅读本提示词 §3 全部"必读文档" | [ ] |
| 5 | 阅读 `docs/ARCHITECTURE.md` §6 依赖矩阵 | [ ] |
| 6 | 填写 `management/HANDOFF_TEMPLATE.md` 第 0 节 | [ ] |

## 1. 阶段目标

1. 建立可运行、可测试、可扩展的 monorepo 骨架：Flutter 客户端（workspace + apps + packages）与 FastAPI 后端（空壳）。
2. 建立 CI 基线：格式检查、静态分析、单元测试、依赖边界检查。
3. 建立统一工程约定：目录、lint、格式化、环境变量模板、Git 忽略、**依赖审批**、**包名确认**。

## 2. 前置依赖

- PHASE-02 `COMPLETED`（架构与依赖规则）。
- PHASE-04 `COMPLETED`（API 契约，用于生成 client 骨架）。
- **D-03 包名与发布者已确认**（`applicationId` / Publisher Identity），否则本阶段阻塞。

## 3. 必读文档

| 文档 | 关注章节 |
| --- | --- |
| `AGENTS.md` | §0、§2 技术栈、§4 命名、§5 目录职责、§10 测试规范 |
| `management/PHASE_STATUS.md` / `management/PHASE_DEPENDENCIES.md` / `management/DECISION_LOG.md` | 全文（D-03、D-08、D-09、D-10） |
| `docs/ARCHITECTURE.md` | §3 客户端结构（§3.1 workspace、§3.3 测试目录）、§4 后端、§6 依赖矩阵 |
| `docs/TEST_PLAN.md` | §2 覆盖率门槛、§12 测试命令 |
| `docs/DATABASE.md` | §1.3 迁移工具约定（`backend/alembic/`） |
| `docs/PROJECT_PLAN.md` | §5.1 平台矩阵（最低版本 D-10）、§9.1 依赖审批表 |
| `docs/OPEN_QUESTIONS.md` | Q-08、Q-19、Q-20 |

## 4. 详细执行任务

| 序号 | 任务 | 产出 |
| --- | --- | --- |
| T-06-1 | 初始化 `client/` Flutter **pub workspace**：根 `pubspec.yaml`（`workspace:`）+ `apps/ledger_app` + `packages/{ledger_domain,ledger_data,ledger_ui}`（各含 `resolution: workspace`） | pubspec 文件 |
| T-06-2 | 配置根 `analysis_options.yaml`（`strict-casts`、`strict-raw-types`、禁止 `print`、`avoid_dynamic_calls`） | 客户端 |
| T-06-3 | 配置 `ledger_domain` 为纯 Dart 包（`publish_to: none`，无 Flutter 依赖） | 依赖约束 |
| T-06-4 | 建立**测试目录**：各包 `test/`、`apps/ledger_app/test/`、`apps/ledger_app/integration_test/`（各含 `.gitkeep` 或冒烟测试） | 目录 |
| T-06-5 | 初始化 `backend/`（`pyproject.toml`、`app/main.py` 仅 `/health`、`uvicorn` 可启动） | 后端骨架 |
| T-06-6 | 建立 `backend/tests/{unit,api,integration}` 与 `tests/{contract,e2e,fixtures}`（`tests/fixtures/accounting/` 先放 1 个示例夹具） | 目录 |
| T-06-7 | 配置 Ruff + mypy（或 pyright）+ pytest 配置 | 质量工具 |
| T-06-8 | 创建 `.env.example`（不含真实密钥）；确认 `.gitignore` 已排除 `.env`、`*.db`、`build/`、`.dart_tool/` | 环境模板 |
| T-06-9 | 编写 `scripts/check_deps.py`：解析 `pubspec.yaml` 与 Python import，断言 ARCHITECTURE §6 禁止项 | 依赖边界脚本 |
| T-06-10 | 编写 CI 配置 `.github/workflows/ci.yml`：`analyze` / `test-client` / `test-backend` / `dependency-guard` / `consistency` 五个 job | CI |
| T-06-11 | 编写 API client 骨架：Dio 实例封装、拦截器占位、错误模型（**不含业务端点**） | `ledger_data` |
| T-06-12 | 建立 1 个 domain 冒烟测试 + 1 个后端 `/health` 测试 + 1 个 Flutter widget 冒烟测试 | 测试基线 |
| T-06-13 | **依赖审批**：逐项核对 PROJECT_PLAN §9.1，把"待审批"项（`timezone`、`flutter_timezone`、`flutter_secure_storage`、`uuid`、`path_provider`、`file_picker`、`intl`）结论写入 `DECISION_LOG.md` | 审批记录 |
| T-06-14 | **包名确认**：`applicationId` / Publisher Identity 写入 `DECISION_LOG.md` 与 `android/app/build.gradle.kts`、`windows/runner/Runner.rc` | 包名 |
| T-06-15 | **最低版本验证**：验证 Flutter/插件与 Android 10（API 29）、Windows 10 22H2 兼容性，记录结论（Q-19/Q-20） | 兼容性记录 |
| T-06-16 | 验证 `flutter build windows --debug` 与 `flutter build apk --debug`（仅验证，不发布） | 报告 |
| T-06-17 | 更新 README 快速开始命令 | README |
| T-06-18 | 更新台账 | `management/*` |

## 5. 允许修改范围

- `client/**`、`backend/**`、`deploy/env/**`、`tests/**`（仅骨架）、`scripts/**`、`.github/**`、`.gitignore`。
- `README.md` 快速开始章节。
- `management/*`（台账与依赖审批记录）。

## 6. 禁止修改范围

- 不得实现任何业务功能（无账户/交易/预算 UI 或 API）。
- 不得实现数据库模型或迁移（PHASE-09/13）。
- 不得修改 `docs/` 中的冻结契约（如需变更走对应阶段）。
- 不得引入未在依赖审批表中批准的依赖。
- 不得创建 `backend/migrations/`。

## 7. 技术约束

1. 依赖版本在 `pubspec.lock` 与 `pyproject.toml` 锁定，并在 `AGENTS.md`/`PROJECT_PLAN §9.1` 记录关键版本。
2. 禁止引入 `freezed`/`json_serializable` 之外的 codegen（以 PHASE-02 结论为准）。
3. 客户端 domain 包禁止引入 Flutter。
4. 后端在此阶段**不连数据库**（仅 `/health`）。
5. 所有 lint 规则必须能在 CI 执行。
6. 测试命令必须真实可运行（见 TEST_PLAN §12），路径必须存在。

## 8. 预期交付文件

```
client/pubspec.yaml                      # workspace 根
client/analysis_options.yaml
client/apps/ledger_app/{pubspec.yaml,lib/main.dart,test/,integration_test/}
client/packages/ledger_domain/{pubspec.yaml,lib/ledger_domain.dart,test/}
client/packages/ledger_data/{pubspec.yaml,lib/ledger_data.dart,test/}
client/packages/ledger_ui/{pubspec.yaml,lib/ledger_ui.dart,test/}
backend/{pyproject.toml,app/main.py,tests/{unit,api,integration}}
backend/alembic/env.py                   # 仅初始化，无 revision
tests/{contract,e2e,fixtures/accounting}
scripts/{check_deps.py,check_consistency.ps1}
.github/workflows/ci.yml
.env.example
```

## 9. 验收标准

1. `flutter analyze` 零 error、零 warning（info 允许）。
2. `cd client/packages/ledger_domain && dart test` 通过；`cd client/apps/ledger_app && flutter test` 通过。
3. `cd backend && python -m pytest -q` 通过（至少 `/health`）。
4. `uvicorn app.main:app` 能启动并返回 `{"status":"ok"}`。
5. `python scripts/check_deps.py` 能检出故意引入的越界依赖（用临时注释验证后移除）。
6. `git status` 中无构建产物（`.gitignore` 生效）；`git remote -v` 为空。
7. CI 配置语法有效（`act` dry-run 或人工审阅）。
8. 依赖审批表全部有结论；包名已确认；最低版本验证结论已记录。
9. `Test-Path backend/migrations` 为 `False`。

## 10. 测试要求

```bash
cd client && flutter pub get && flutter analyze
cd client/packages/ledger_domain && dart test
cd client/packages/ledger_data   && flutter test
cd client/packages/ledger_ui     && flutter test
cd client/apps/ledger_app        && flutter test

cd backend && python -m pytest -q
cd backend && uvicorn app.main:app --port 8000   # 冒烟

python scripts/check_deps.py
pwsh -File scripts/check_consistency.ps1
git status --short && git remote -v
```

必须附命令输出摘要。**不得伪造通过结果**。

## 11. 人工确认事项

1. 新增依赖清单确认（每项附理由）。
2. **包名与应用 ID（D-03 / Q-08）—— 本阶段硬门禁**。
3. CI 平台选择（GitHub Actions / GitLab CI / 其他）。
4. 最低版本策略确认（Q-19 / Q-20）。

## 12. 失败处理要求

- 若本机缺少 Flutter SDK：登记 `BLOCKED`，说明缺失组件与安装步骤，**不得伪造通过**。
- 若缺少 Docker：不影响本阶段（后端不连库），记录并在 PHASE-13 处理。
- 若包名未确认：本阶段**阻塞**，不得自行编造域名或发布者标识。
- 若依赖冲突：优先降级版本而非引入替代库，并记录取舍。

## 13. 阶段完成条件

1. §9 全部满足。
2. 测试命令已实际执行并记录输出。
3. 依赖审批、包名确认、最低版本验证三项结论已入 `DECISION_LOG.md`。
4. 人工确认依赖清单与包名。

## 14. 下一阶段交接要求

- 交接单需提供：目录树、依赖清单与版本、测试命令与结果、CI job 说明、包名、最低版本结论。
- PHASE-07/08/09/13 均以此为起点。
