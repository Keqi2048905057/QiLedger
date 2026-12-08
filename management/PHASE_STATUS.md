# 阶段状态台账（PHASE_STATUS）

| 项目 | 内容 |
| --- | --- |
| 台账版本 | v1.0（PHASE-00 初始化） |
| 最后更新 | 2026-12-08 |
| 状态取值 | NOT_STARTED / IN_PROGRESS / BLOCKED / REVIEW_REQUIRED / COMPLETED / REJECTED |

> **规则**
> 1. 只有"证据齐全"（交付文件存在 + 测试命令已运行 + 输出已记录 + 人工审核通过）才允许 `COMPLETED`。
> 2. Agent 只能把状态改为 `IN_PROGRESS`、`BLOCKED`、`REVIEW_REQUIRED`；`COMPLETED` 与 `REJECTED` 只能由人工审核后写入。
> 3. 每次状态变化必须在"历史"列追加一行（日期 + 变更 + 证据链接）。
> 4. 本表的阶段名称与前置依赖必须与 `docs/PROJECT_PLAN.md` 第 17 节、`management/PHASE_DEPENDENCIES.md` 完全一致。

---

## 0. 状态总览

| 阶段 | 名称 | 类型 | 状态 | 前置条件 | 交付文件 | 测试 | 未解决问题 | 审核 |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| PHASE-00 | 项目管理初始化 | 管理 | REVIEW_REQUIRED | — | 见 1.1 | 文档一致性只读校验（脚本 + 人工交叉比对） | Q-01/Q-07/Q-08 待人工确认 | 待人工 |
| PHASE-01 | 产品需求确认 | 文档 | NOT_STARTED | 00 COMPLETED | — | — | — | — |
| PHASE-02 | 系统架构设计 | 文档 | NOT_STARTED | 01 COMPLETED | — | — | — | — |
| PHASE-03 | 数据库设计 | 文档 | NOT_STARTED | 02 COMPLETED；ADR-001 已决 | — | — | — | — |
| PHASE-04 | API 与同步协议设计 | 文档 | NOT_STARTED | 02、03 COMPLETED | — | — | — | — |
| PHASE-05 | UI/UX 设计 | 文档 | NOT_STARTED | 01、02 COMPLETED | — | — | — | — |
| PHASE-06 | 工程脚手架 | 代码 | NOT_STARTED | 02、04 COMPLETED | — | — | — | — |
| PHASE-07 | Flutter 应用外壳 | 代码 | NOT_STARTED | 05、06 COMPLETED | — | — | — | — |
| PHASE-08 | 账务引擎 | 代码 | NOT_STARTED | 01、03、05 COMPLETED | — | — | — | — |
| PHASE-09 | 本地数据库 | 代码 | NOT_STARTED | 03、06、08 COMPLETED | — | — | — | — |
| PHASE-10 | 账户与分类 | 代码 | NOT_STARTED | 07、08、09 COMPLETED | — | — | — | — |
| PHASE-11 | 交易管理 | 代码 | NOT_STARTED | 08、09、10 COMPLETED | — | — | — | — |
| PHASE-12 | 首页/预算/统计 | 代码 | NOT_STARTED | 11 COMPLETED | — | — | — | — |
| PHASE-13 | 后端基座与认证 | 代码 | NOT_STARTED | 02、04、06 COMPLETED | — | — | — | — |
| PHASE-14 | 后端业务 API | 代码 | NOT_STARTED | 13 COMPLETED | — | — | — | — |
| PHASE-15 | 跨设备同步 | 代码 | NOT_STARTED | 09、11、12、14 COMPLETED | — | — | — | — |
| PHASE-16 | 安全/备份/导入导出 | 代码 | NOT_STARTED | 11、13 COMPLETED | — | — | — | — |
| PHASE-17 | 集成测试 | 测试 | NOT_STARTED | 12、15、16 COMPLETED | — | — | — | — |
| PHASE-18 | 发布部署 | 运维 | NOT_STARTED | 14、17 COMPLETED | — | — | — | — |

---

## 1. PHASE-00 详情（本轮）

### 1.1 交付文件

| 类别 | 文件 | 存在 | 说明 |
| --- | --- | --- | --- |
| 根 | AGENTS.md | 是 | 长期执行规则 |
| 根 | README.md | 是 | 入口与阶段导航 |
| docs | 13 份设计文档 + OPEN_QUESTIONS + GLOSSARY | 是 | 见报告清单 |
| docs/decisions | ADR-001-TECH-STACK.md | 是 | 状态 Proposed |
| prompts | 00 ~ 18 共 19 份 | 是 | 统一结构 |
| management | PHASE_STATUS / PHASE_DEPENDENCIES / CHANGELOG / HANDOFF_TEMPLATE / DECISION_LOG | 是 | |
| 目录 | client/ backend/ deploy/ tests/ writeups/ | 是 | 空占位 + .gitkeep |

### 1.2 测试情况

| 检查项 | 方法 | 结果 |
| --- | --- | --- |
| 文档存在性 | 脚本枚举 + 人工核对 | 待本轮末尾输出（见最终报告） |
| 文档一致性 | 交叉比对（阶段名/依赖/状态） | 待本轮末尾输出 |
| 乱码与截断 | 扫描 U+FFFD 与异常字符 | 待本轮末尾输出 |
| 内容完整性 | 关键章节存在性检查 | 待本轮末尾输出 |

### 1.3 未解决问题

- Q-01 PostgreSQL 是否确认（阻塞 PHASE-03 冻结）。
- Q-07 冲突策略细节（阻塞 PHASE-04 冻结）。
- Q-08 包名/应用名（阻塞 PHASE-06）。

### 1.4 审核结论

**待人工审核。** 审核通过后把本行改为 `COMPLETED`，并解锁 PHASE-01。

### 1.5 历史

| 日期 | 变更 | 证据 |
| --- | --- | --- |
| 2026-12-08 | 建立台账，PHASE-00 -> REVIEW_REQUIRED | 本文件 + 最终初始化报告 |

---

## 2. 阶段记录模板（后续阶段复制使用）

```
### PHASE-XX 详情

#### 交付文件
| 文件 | 说明 |

#### 测试情况
| 命令 | 结果 | 摘要 |

#### 未解决问题
- 

#### 人工确认事项
- 

#### 审核结论
#### 历史
| 日期 | 变更 | 证据 |
```

---

## 3. 全局未解决问题（跨阶段）

| ID | 问题 | 阻塞阶段 | 状态 |
| --- | --- | --- | --- |
| Q-01 | 主数据库选型 | 03 | OPEN |
| Q-02 | Drift codegen | 06 | OPEN |
| Q-03 | Riverpod codegen | 06 | OPEN |
| Q-04 | SQLCipher 时机 | 09 | OPEN |
| Q-05 | Windows 分发形态 | 18 | OPEN |
| Q-06 | Android 后台同步 | 15 | OPEN |
| Q-07 | 冲突策略细节 | 04 | OPEN |
| Q-08 | 包名/应用名 | 06 | OPEN |
| Q-09 | 余额缓存列 | 03 | OPEN |
| T-01 | 本机未安装 Flutter SDK（PHASE-00 已用 Get-Command flutter 验证不存在） | 06 | OPEN |
| T-02 | 本机未安装 Docker（PHASE-00 已用 Get-Command docker 验证不存在） | 13 | OPEN |
| T-03 | 本机 Python 3.11.9 可用（PHASE-13 建议 3.12） | 13 | OPEN |