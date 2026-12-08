# PHASE-15 跨设备同步

| 字段 | 内容 |
| --- | --- |
| 阶段编号 | PHASE-15 |
| 阶段名称 | 跨设备同步（Outbox、增量拉取、幂等、三向合并、冲突、设备会话撤销） |
| 阶段类型 | 代码 |
| 前置依赖 | PHASE-09、PHASE-11、PHASE-12、PHASE-14 COMPLETED |
| 当前状态 | NOT_STARTED |

---

## 0. 开卷确认（AGENTS.md §0 强制）

| # | 动作 | 完成 |
| --- | --- | --- |
| 1 | 完整阅读 `AGENTS.md` | [ ] |
| 2 | 阅读 `management/PHASE_STATUS.md`（确认 09、11、12、14 为 COMPLETED） | [ ] |
| 3 | 阅读 `management/PHASE_DEPENDENCIES.md` | [ ] |
| 4 | 阅读本提示词 §3 全部"必读文档" | [ ] |
| 5 | 阅读 `docs/ARCHITECTURE.md` §6 依赖矩阵 | [ ] |
| 6 | 填写 `management/HANDOFF_TEMPLATE.md` 第 0 节 | [ ] |

## 1. 阶段目标

1. 实现客户端同步引擎与服务端 `/sync/*` 端点，完成 Android ↔ 云端 ↔ Windows 双向同步。
2. 达成：幂等、`change_log.seq` 增量游标、双版本语义、三向合并、冲突留痕与解决、删除传播、首次 bootstrap、匿名合并、断网恢复、设备撤销保护。
3. 通过 **SY-T1 ~ SY-T22 全部用例**（未通过不得验收多设备同步）。

## 2. 前置依赖

- PHASE-09 `COMPLETED`（Outbox 表/DAO/折叠规则）。
- PHASE-11 `COMPLETED`（业务写入产生 Outbox）。
- PHASE-12 `COMPLETED`（首页需在同步后刷新）。
- PHASE-14 `COMPLETED`（业务 API 与 `change_log`）。
- PHASE-13 `COMPLETED`（设备 API 与撤销语义）。

## 3. 必读文档

| 文档 | 关注章节 |
| --- | --- |
| `AGENTS.md` | §0、§8 同步规范 |
| `management/PHASE_STATUS.md` / `management/PHASE_DEPENDENCIES.md` / `management/DECISION_LOG.md` | 全文（D-02 财务字段禁止自动合并、DL-14 游标、DL-15 冲突同步模型） |
| `docs/SYNC_PROTOCOL.md` | **全文**（§2 双版本、§3 Outbox、§4 push、§5 pull、§6 冲突、§7 bootstrap、§8 匿名合并、§9 删除、§11.5 设备撤销、§12 状态机、§13 测试） |
| `docs/API_SPEC.md` | §4 同步 API |
| `docs/DATABASE.md` | §3.9/§3.10/§3.11、§4.6–§4.8 |
| `docs/ACCOUNTING_RULES.md` | §0 INV-09/INV-10（派生值不参与合并） |
| `docs/SECURITY.md` | §3 授权、§11 SEC-13/15/19 |
| `docs/UI_COMPONENTS.md` | ConflictDiffView、SyncStatusBanner、MergeProgressView |

## 4. 详细执行任务

| 序号 | 任务 | 要点 |
| --- | --- | --- |
| T-15-1 | 实现服务端 `POST /sync/push`（批次、判定表 T1~T9、单事务、`batch_id`） | SYNC §4 |
| T-15-2 | 实现服务端 `GET /sync/pull`（`change_log.seq` 游标、`next_cursor`、`has_more`、410） | SYNC §5 |
| T-15-3 | 实现服务端 `GET /sync/bootstrap`（`snapshot_cursor` 分页、只发未删除） | SYNC §7 |
| T-15-4 | 实现 `GET /sync/conflicts`（列表、分页、状态筛选） | SYNC §6.7 |
| T-15-5 | 实现 `POST /sync/conflicts/{id}/resolve`（**返回权威数据**、写 `change_log`、`CONFLICT_STALE`、幂等） | SYNC §6.6 R-01~R-06 |
| T-15-6 | 实现三向合并（F/S/W/M 四级；财务字段拒合并） | SYNC §6.2/§6.4 |
| T-15-7 | 实现冲突状态机（服务端 `sync_conflicts.status` 与客户端 `conflicts.status` 同一张表） | SYNC §6.5 |
| T-15-8 | 实现 `ENTITY_CONFLICT_PENDING` 拦截 | SYNC T3/T5/T7 后续 |
| T-15-9 | 实现客户端 `SyncEngine`：状态机、互斥、调度（防抖/定时/网络恢复）、单实例锁 | SYNC §12.1 |
| T-15-10 | 实现客户端 push（折叠、分批、结果处理、`version`/`sync_base_version` 写回） | SYNC §3.4/§4 |
| T-15-11 | 实现客户端 pull（单事务应用、**本地有 pending 不覆盖**、游标推进） | SYNC PL-01~PL-07 |
| T-15-12 | 实现客户端 bootstrap（清空重建 + 游标 + 本地 pending 保护） | SYNC §7 |
| T-15-13 | 实现匿名本地数据合并上传（`local_user_uuid`、依赖顺序、可重入） | SYNC §8 |
| T-15-14 | 实现冲突中心 UI（对比视图 + 三种解决方式 + 过期提示） | P19 |
| T-15-15 | 实现同步状态展示（P21 + 全局横幅） | SYNC §12 |
| T-15-16 | 实现令牌刷新注入（Dio 拦截器，401 单飞刷新重试） | SECURITY TK-01~03 |
| T-15-17 | 实现**设备被撤销后的处理**（`suspended`、保留 outbox、重新登录改写 `device_id`） | SYNC §11.5 |
| T-15-18 | 实现设置页**同步开关**（DL-07：PHASE-15 归属） | 关闭后不请求，写入仍入 outbox |
| T-15-19 | 实现冲突记录的 pull 应用（`entity='conflict'` 的 change） | SYNC §6.7 |
| T-15-20 | 编写同步集成测试（双客户端实例 + 真实后端），覆盖 SY-T1~SY-T22 | 全量 |
| T-15-21 | 更新台账 | `management/*` |

## 5. 允许修改范围

- `backend/app/api/v1/sync.py`、`backend/app/services/{sync_service,conflict_service}.py`、`backend/app/schemas/sync.py`。
- `client/packages/ledger_data/lib/src/sync/**`、`client/apps/ledger_app/lib/application/sync/**`。
- `client/apps/ledger_app/lib/presentation/pages/{settings,conflicts}/**`。
- `tests/e2e/sync_*`、`tests/fixtures/sync/field_tiers.json`（若采纳 Q-15）。

## 6. 禁止修改范围

- 不得修改账务规则、业务写入逻辑（若需要，回到对应阶段）。
- 不得引入 WebSocket/推送服务（MVP 仅轮询/触发）。
- 不得改为物理删除传播。
- 不得跳过冲突直接覆盖（破坏数据完整性）。
- 不得恢复 v1.0 已废弃的批次序号与推送提示字段（见 SYNC_PROTOCOL §14 已移除项），也不得恢复"跳过自身回放"优化。

## 7. 技术约束

1. push 批次单事务；任一失败整批回滚。
2. 客户端应用 pull 单事务，游标仅在成功后推进。
3. 财务字段（F 级）冲突必须人工介入（D-02）。
4. 服务端仲裁使用 `server_updated_at`，不信任客户端时钟。
5. 同步的 `user_id` 只来自令牌。
6. 单次请求 ≤ 200 op / ≤ 1MB。
7. 幂等键 `(user_id, client_op_id)` 唯一；折叠必须换新 `client_op_id`（O-10）。
8. 本地编辑只增 `local_revision`（A-11）。

## 8. 预期交付文件

```
backend/app/api/v1/sync.py
backend/app/services/{sync_service.py,conflict_service.py}
backend/app/schemas/sync.py
backend/tests/api/{test_sync_push,test_sync_pull,test_sync_bootstrap,test_sync_conflicts}.py
backend/tests/integration/test_conflict_state_machine.py
client/packages/ledger_data/lib/src/sync/
  sync_engine.dart  sync_state_machine.dart  push_worker.dart  pull_worker.dart
  conflict_queue.dart  sync_scheduler.dart  merge_progress.dart
client/apps/ledger_app/lib/presentation/pages/
  conflicts/{conflict_list_page,conflict_detail_page}.dart
  settings/{sync_status_page,sync_settings_page,device_management_page}.dart
tests/e2e/sync_{two_device,idempotency,conflict,offline,merge,device_revoked,coalesce,restore}_test.py
tests/fixtures/sync/field_tiers.json
```

## 9. 验收标准

1. **SY-T1 ~ SY-T22 全部通过**（每条附证据）。
2. 双端交替 200 条后数据哈希一致（G3）。
3. 重复推送 10 次不产生重复（`idempotent_replay=true`）。
4. 断网 5 次中途恢复后一致。
5. 同时修改金额产生 `conflict_kind='field'`，UI 可解决，解决后两端一致。
6. 删除 vs 修改产生 `delete_vs_update`，服务端保持未删除。
7. 删除→恢复不被折叠；`restore_epoch` 生效。
8. 连续编辑 5 次折叠为 1 条，`base_version`/`base_payload` 为最早基线。
9. 新设备 bootstrap 后与源设备一致；设备 id 复用后能收到自身历史写入（PL-06）。
10. 离线 300 条登录合并无重复（含断网重入）。
11. **设备被撤销后**：同步 `suspended`、outbox 保留、重新登录后可继续推送。
12. 首页在同步完成后自动刷新。
13. 冲突中心三种解决方式可用且幂等；`CONFLICT_STALE` 正确处理。
14. 同步开关关闭后无网络请求，`pending_count` 正确。

## 10. 测试要求

```bash
# 后端
cd backend && python -m pytest tests/api -q
cd backend && python -m pytest tests/integration/test_conflict_state_machine.py -q

# 跨端 E2E（需后端运行）
cd backend && python -m pytest ../tests/e2e -q

# 客户端
cd client/apps/ledger_app && flutter test
cd client/apps/ledger_app && flutter test integration_test/sync_two_device_test.dart -d <device>
```

同步测试需使用独立测试数据库与隔离用户。附逐条 `SY-T` 通过证据。

## 11. 人工确认事项

1. Q-06 Android 后台同步是否进 MVP（已决：不做）。
2. F 级字段清单最终确认（D-02）。
3. 自动同步频率（5 分钟）是否合适。
4. Q-17 是否提供"批量按服务端保留"。

## 12. 失败处理要求

- 若某 `SY-T` 用例无法通过：**不得验收同步阶段**，状态置 `BLOCKED`，列出用例与现象。
- 若发现数据丢失：立即停止，回滚至 PHASE-14 状态，记录根因。
- 若冲突导致阻塞用户：提供"全部按服务端保留"的批量操作（若 Q-17 采纳），必须留痕。
- 不得用"降低测试断言"换取通过。

## 13. 阶段完成条件

1. §9 全部满足。
2. `SY-T1..T22` 报告已附（逐条证据）。
3. 测试命令已实际运行，输出入交接单。
4. PHASE_STATUS 更新为 `REVIEW_REQUIRED`。

## 14. 下一阶段交接要求

- 交接单需提供：同步流程图、状态机实现说明、冲突用例矩阵、设备撤销处理说明、已知边界。
- PHASE-16 与 PHASE-17 以此为基础做安全与端到端验证。
