# PHASE-17 集成测试

| 字段 | 内容 |
| --- | --- |
| 阶段编号 | PHASE-17 |
| 阶段名称 | 集成测试与发布前验收 |
| 阶段类型 | 测试 |
| 前置依赖 | PHASE-12、PHASE-15、PHASE-16 |
| 当前状态 | NOT_STARTED |

---

## 0. 开卷确认（AGENTS.md §0 强制）

| # | 动作 | 完成 |
| --- | --- | --- |
| 1 | 完整阅读 `AGENTS.md` | [ ] |
| 2 | 阅读 `management/PHASE_STATUS.md`（确认 12、15、16 为 COMPLETED） | [ ] |
| 3 | 阅读 `management/PHASE_DEPENDENCIES.md` | [ ] |
| 4 | 阅读本提示词 §3 全部"必读文档" | [ ] |
| 5 | 阅读 `docs/ARCHITECTURE.md` §6 依赖矩阵 | [ ] |
| 6 | 填写 `management/HANDOFF_TEMPLATE.md` 第 0 节 | [ ] |

## 1. 阶段目标

1. 执行全链路集成与端到端测试，验证 **G1–G6** 六项 MVP 硬指标。
2. 完成性能、兼容性、故障注入、安全回归、**跨端派生值一致性**检查。
3. 产出可审计的测试报告与缺陷清单，作为发布前置门禁。

## 2. 前置依赖

- PHASE-12（客户端功能完整）。
- PHASE-15（同步可用且 `SY-T1~T22` 全绿）。
- PHASE-16（数据主权能力可用）。

## 3. 必读文档

| 文档 | 关注章节 |
| --- | --- |
| `AGENTS.md` | §0、§9 测试规范 |
| `management/PHASE_STATUS.md` / `management/PHASE_DEPENDENCIES.md` / `management/DECISION_LOG.md` | 全文（D-04 跨端一致性、D-10 最低版本） |
| `docs/TEST_PLAN.md` | **全文**（§9 G 指标、§10 发布验收、§12 命令） |
| `docs/PROJECT_PLAN.md` | §3 G1–G6、§19 验收标准 |
| `docs/SYNC_PROTOCOL.md` | §13 测试清单 |
| `docs/SECURITY.md` | §11 安全测试清单 |
| `docs/ACCOUNTING_RULES.md` | §0 不变量、§12 共享夹具 |
| `docs/UI_UX_SPEC.md` | §4 页面清单（E2E 覆盖） |

## 4. 详细执行任务

| 序号 | 任务 | 要点 |
| --- | --- | --- |
| T-17-1 | 搭建测试环境矩阵（Android 10/12/14/15 真机或模拟器、Windows 10 22H2 / 11、后端容器） | 记录版本 |
| T-17-2 | 执行 G1 离线完整可用（含匿名模式，全程飞行模式） | 全部写操作 |
| T-17-3 | 执行 G2 账务等式零误差（1000 组随机账本 + 服务端一致性） | INV-01~INV-11 |
| T-17-4 | 执行 **跨端派生值一致性**（Dart vs Python，读共享夹具） | 误差必须为 0 |
| T-17-5 | 执行 G3 双端同步一致（200 条交替 + 哈希比对） | — |
| T-17-6 | 执行 G4 幂等与断点（重复 10 次 + 断网 5 次） | — |
| T-17-7 | 执行 G5 导出导入等价（往返） | 含时间锚点 |
| T-17-8 | 执行 G6 性能基准（启动/滚动/查询/同步） | 双端 |
| T-17-9 | 执行安全回归 SEC-01 ~ SEC-19 | 自动化 |
| T-17-10 | 执行兼容性矩阵抽检（Android 10+ / Win10 22H2+、DPI、分辨率） | 记录结果 |
| T-17-11 | 执行故障注入：磁盘满、时钟回拨、服务端重启、令牌过期、**WAL 备份恢复** | — |
| T-17-12 | 执行升级测试：v1 schema 库升级到当前版本数据不丢 | 含 `occurred_local_date` 回填 |
| T-17-13 | 执行设备撤销与重新登录场景（SY-T19） | — |
| T-17-14 | 生成缺陷清单（级别、复现步骤、状态） | — |
| T-17-15 | 编写测试报告 `docs/TEST_REPORT_PHASE17.md` | 含全部证据 |
| T-17-16 | 更新 TEST_PLAN（修正与实际不符处） | — |
| T-17-17 | 更新台账 | `management/*` |

## 5. 允许修改范围

- `tests/**`、`writeups/phase-17/**`、新增 `docs/TEST_REPORT_PHASE17.md`。
- 修复测试发现的 P0/P1 缺陷的**最小改动**（需在交接单说明范围）。
- `docs/TEST_PLAN.md`（修订）。

## 6. 禁止修改范围

- 不得为通过测试放宽断言或跳过用例。
- 不得引入新功能。
- 不得修改账务规则或同步协议规避问题（协议本身有问题则登记并走 ADR）。
- 不得伪造测试输出或用模拟结果替代真实运行。

## 7. 技术约束

1. 测试数据必须隔离（独立库、独立用户）。
2. 所有结论必须有命令输出或截图证据。
3. 性能测试必须在目标最低配置设备上执行（Android 10 中端机 / Win10 22H2 4C8G）。
4. 缺陷必须有复现步骤与期望/实际对比。
5. 跨端一致性必须比较同一夹具的**全部派生字段**，不得只比余额。

## 8. 预期交付文件

```
docs/TEST_REPORT_PHASE17.md
tests/e2e/g1_offline_test.py
tests/e2e/g3_sync_consistency_test.py
tests/e2e/g5_roundtrip_test.py
tests/integration/g2_accounting_property_test.py
tests/integration/cross_platform_derived_test.py
client/apps/ledger_app/integration_test/g1_offline_test.dart
scripts/perf/{startup_benchmark.md,aggregate_benchmark.md}
writeups/phase-17/{evidence/,screenshots/,logs/}
```

## 9. 验收标准

1. G1–G6 全部达标（数值写入报告）。
2. **Dart 与 Python 派生值逐值一致**（G2 扩展）。
3. SEC-01~19 全绿。
4. 兼容性矩阵抽检无阻断问题（Android 10+ / Win10 22H2+）。
5. 故障注入用例全部符合预期（无数据丢失/损坏）。
6. 升级测试通过（旧库可直接升级）。
7. 缺陷清单：P0=0，P1=0，P2 ≤ 3 且已记录。
8. 报告中每个结论附证据路径。

## 10. 测试要求

```bash
cd client && flutter analyze && flutter test
cd client/apps/ledger_app && flutter test integration_test/g1_offline_test.dart -d <device>
cd backend && python -m pytest -q --cov=app
cd backend && python -m pytest ../tests/e2e -q
cd backend && python -m pytest tests/integration/test_cross_platform_derived.py -q
cd client/apps/ledger_app && flutter run -d windows --profile   # 性能手动计时
```

## 11. 人工确认事项

1. 兼容性矩阵是否满足业务目标。
2. P2 缺陷是否可发布（逐条确认）。
3. 性能指标是否按目标机型判定。
4. 跨端一致性覆盖范围是否足够。

## 12. 失败处理要求

- 出现 P0/P1：立即停止验收，回到对应阶段修复，本阶段状态置 `BLOCKED`。
- 若性能不达标但功能正常：登记为 P1 并给出优化计划，不得直接发布。
- 若环境缺失（无真机/无 Docker）：记录受限项，明确哪些结论未被验证；**不得声称通过**。

## 13. 阶段完成条件

1. §9 全部满足。
2. 测试报告已提交并人工签署。
3. 测试命令已实际运行，输出入交接单。
4. PHASE_STATUS 更新。

## 14. 下一阶段交接要求

- 交接单需提供：全部验收证据索引、已知问题、发布前剩余风险、跨端一致性结论。
- PHASE-18 只在 PHASE-17 通过后启动。
