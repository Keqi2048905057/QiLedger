# PHASE-00 初始化报告（过程记录）

> 本文件属 `writeups/`（过程记录），**不是验收依据**。正式结论见 `management/PHASE_STATUS.md`。

## 1. 环境检查

| 项 | 结果 |
| --- | --- |
| 工作目录 | `E:\Desktop\Ledger` |
| 初始内容 | 空目录（0 个文件/子目录） |
| 既有 AGENTS.md | 不存在 |
| 既有 README.md | 不存在 |
| 既有代码/设计文档 | 不存在 |
| Git 仓库 | 未初始化 |
| Flutter SDK | 未安装 |
| Python | 3.11.9 |
| Docker | 未安装 |
| Node | 已安装 |

**结论**：工作目录为空，无覆盖风险，可全新建立工程管理体系。

## 2. 技术事实核对

| 事实 | 来源 | 采用方式 |
| --- | --- | --- |
| Drift >= 2.32 原生平台无需 `sqlite3_flutter_libs`，仅需 `package:sqlite3` | drift.simonbinder.eu/platforms/vm | 写入 ADR-001、ARCHITECTURE，避免引入废弃依赖 |
| SQLite 支持部分索引与 JSONB（3.45+） | sqlite.org/jsonb.html | 写入 DATABASE 1.2 |
| PostgreSQL jsonb + GIN 优于 MySQL JSON 索引 | dbvis 对比 + 官方文档 | 写入 ADR-001 比较表 |

## 3. 发现的问题与处理

| 问题 | 处理 |
| --- | --- |
| 写入含反引号的 Markdown 时出现编码损坏（DATABASE.md） | 改用无嵌套代码反引号的写法并重写全文，扫描 U+FFFD 为 0 |
| 技术栈"Flutter 桌面端共用逻辑"与"端间不能共享状态"的表述张力 | 登记 C-01，明确端间一致性仅通过 API |
| 软删除与唯一约束冲突 | 登记 C-05，采用部分唯一索引 |
| 金额整数与多币种小数位冲突 | 登记 C-04，P2 引入 currency_scale |
| 时钟偏移影响 LWW | 登记 C-06，仲裁使用服务端时间 |
| 本机缺 Flutter / Docker | 登记 T-01 / T-02 | 
| PHASE-05 提示词中 docs/xxx.md 占位 | 已修正为真实表述 |

## 4. 目录与文件清单

见最终报告。

## 5. 一致性自检结果

见最终报告第 6 节。