# PHASE-06 工程脚手架

| 字段 | 内容 |
| --- | --- |
| 阶段编号 | PHASE-06 |
| 阶段名称 | 工程脚手架（monorepo + CI 基线） |
| 阶段类型 | 代码 |
| 前置依赖 | PHASE-02、PHASE-04 COMPLETED |

---

## 1. 阶段目标

1. 建立可运行、可测试、可扩展的 monorepo 骨架：Flutter 客户端（apps + packages）与 FastAPI 后端（空壳）。
2. 建立 CI 基线：格式检查、静态分析、单元测试、依赖边界检查。
3. 建立统一工程约定：目录、lint、格式化、环境变量模板、Git 忽略。

## 2. 前置依赖

- PHASE-02 `COMPLETED`（架构与依赖规则）。
- PHASE-04 `COMPLETED`（API 契约，用于生成 client 骨架）。

## 3. 必读文档

- `AGENTS.md` §2 技术栈约束、§4 命名、§5 目录职责。
- `docs/ARCHITECTURE.md` §3/§4/§6。
- `docs/TEST_PLAN.md` §2 覆盖率门槛、§12 测试命令。
- `docs/DATABASE.md` §1.3 迁移工具约定。
- `docs/OPEN_QUESTIONS.md` Q-02/Q-03/Q-08（codegen 与包名）。

## 4. 详细执行任务

| 序号 | 任务 | 产出 |
| --- | --- | --- |
| T-06-1 | 初始化 `client/`（Flutter pub workspace）：`apps/ledger_app` + `packages/ledger_domain` `ledger_data` `ledger_ui` | pubspec 文件 |
| T-06-2 | 配置 `analysis_options.yaml`（strict-casts、strict-raw-types、禁止 print） | 客户端 |
| T-06-3 | 配置 `ledger_domain` 为纯 Dart 包（`publish_to: none`，无 Flutter 依赖） | 依赖约束 |
| T-06-4 | 初始化 `backend/`（pyproject.toml、app/main.py 仅含 /health、uvicorn 可启动） | 后端骨架 |
| T-06-5 | 配置 Ruff + mypy（或 pyright）+ pytest 配置 | 质量工具 |
| T-06-6 | 创建 `.env.example`（不含真实密钥）与 `deploy/env/.gitkeep` | 环境模板 |
| T-06-7 | 创建 `.gitignore`（Flutter build、venv、`.env`、`.dart_tool`、`*.db`） | 仓库根 |
| T-06-8 | 编写 `scripts/check_deps.dart` 或 Python 脚本，实现依赖边界检查 | CI 脚本 |
| T-06-9 | 编写 CI 配置（GitHub Actions 或等价）：analyze + test + backend test + deps check | `.github/workflows/ci.yml` |
| T-06-10 | 编写 API client 骨架：Dio 实例封装、拦截器占位、错误模型（不含业务端点） | ledger_data |
| T-06-11 | 建立 1 个领域包冒烟测试与 1 个后端 `/health` 测试 | 测试基线 |
| T-06-12 | 验证 `flutter build windows --debug` 与 `flutter build apk --debug` 是否可执行（仅验证，不发布） | 报告 |
| T-06-13 | 更新 AGENTS.md 中"快速开始"命令（如有变化） | AGENTS |

## 5. 允许修改范围

- `client/**`、`backend/**`、`deploy/env/**`、`tests/**`（仅骨架）、`.gitignore`、`.github/**`、`scripts/**`。
- `README.md` 快速开始章节。

## 6. 禁止修改范围

- 不得实现任何业务功能（无账户/交易/预算 UI 或 API）。
- 不得实现数据库模型或迁移（PHASE-09/13）。
- 不得修改 `docs/` 中的冻结契约（如需变更走对应阶段）。
- 不得引入未在 `pubspec` 评审清单中的依赖。

## 7. 技术约束

1. 依赖版本在 `pubspec.lock` 与 `pyproject.toml` 锁定，并在 `AGENTS.md` 记录关键版本。
2. 禁止引入 `freezed`/`json_serializable` 之外的 codegen（PHASE-02 评审结论为准）。
3. 客户端禁止在 domain 包引入 Flutter。
4. 后端禁止在此阶段连接数据库（仅 `/health`）。
5. 所有 lint 规则必须能在 CI 中执行。

## 8. 预期交付文件

```
client/apps/ledger_app/{pubspec.yaml,lib/main.dart,analysis_options.yaml}
client/packages/ledger_domain/{pubspec.yaml,lib/ledger_domain.dart,test/}
client/packages/ledger_data/{pubspec.yaml,lib/ledger_data.dart}
client/packages/ledger_ui/{pubspec.yaml,lib/ledger_ui.dart}
backend/{pyproject.toml,app/main.py,tests/test_health.py}
scripts/check_deps.*
.github/workflows/ci.yml
.env.example
.gitignore
```

## 9. 验收标准

1. `flutter analyze` 零 error、零 warning（允许 info）。
2. `flutter test` 通过（至少 1 个冒烟测试）。
3. `cd backend && pytest -q` 通过（至少 `/health` 测试）。
4. `python app/main.py` 或 `uvicorn app.main:app` 能启动并返回 `{"status":"ok"}`。
5. 依赖边界脚本能检出故意引入的越界依赖（用临时注释验证后移除）。
6. `git status` 中无构建产物（`.gitignore` 生效）。
7. CI 配置文件语法有效（可在本地用 act 或 dry-run，或人工审阅）。

## 10. 测试要求

```bash
flutter pub get
flutter analyze
flutter test
cd backend && python -m pytest -q
python scripts/check_deps.py     # 或 dart scripts/check_deps.dart
```

必须附命令输出摘要。

## 11. 人工确认事项

1. 新增依赖清单确认（每一项附理由）。
2. 包名与应用 ID（Q-08）。
3. CI 平台选择（GitHub Actions / GitLab CI / 其他）。

## 12. 失败处理要求

- 若本机缺少 Flutter SDK：登记 BLOCKED，说明缺少的组件与安装步骤，不得伪造通过结果。
- 若缺少 Docker：不影响本阶段（后端不连库），记录并在 PHASE-13 处理。
- 若依赖冲突：优先降级版本而非引入替代库；记录取舍。

## 13. 阶段完成条件

1. 第 9 节全部满足。
2. 测试命令已执行并记录输出。
3. CI 配置存在且可解释每条 job。
4. 人工确认依赖清单。

## 14. 下一阶段交接要求

- 交接单需提供：目录树、依赖清单与版本、测试命令与结果、CI job 说明。
- PHASE-07/08/13 均以此为起点。