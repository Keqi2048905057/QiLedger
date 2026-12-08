# PHASE-15 跨设备同步

| 字段 | 内容 |
| --- | --- |
| 阶段编号 | PHASE-15 |
| 阶段名称 | 跨设备同步（Outbox、增量拉取、幂等、冲突） |
| 阶段类型 | 代码 |
| 前置依赖 | PHASE-09、PHASE-11、PHASE-12、PHASE-14 COMPLETED |

---

## 1. 阶段目标

1. 实现客户端同步引擎与服务端 `/sync/*` 端点，完成 Android ↔ 云端 ↔ Windows 双向同步。
2. 达成：幂等、增量游标、版本检测、冲突留痕与解决、删除传播、首次 bootstrap、断网恢复。
3. 通过 SY-T1..SY-T12 全部用例（**未通过不得验收多设备同步**）。

## 2. 前置依赖

- PHASE-09 `COMPLETED`（Outbox 表与 DAO）。
- PHASE-11 `COMPLETED`（业务写入产生 Outbox）。
- PHASE-12 `COMPLETED`（首页需在同步后刷新）。
- PHASE-14 `COMPLETED`（业务 API 与 change_log）。

## 3. 必读文档

- `docs/SYNC_PROTOCOL.md` 全文（尤其 §4-§12）。
- `docs/API_SPEC.md` §4 同步 API。
- `docs/DATABASE.md` §3.9/§3.10/§3.11/§4.1-§4.3。
- `docs/SECURITY.md` §3（同步层用户域校验）。

## 4. 详细执行任务

| 序号 | 任务 | 要点 |
| --- | --- | --- |
| T-15-1 | 实现服务端 `POST /sync/push`（批次处理、判定表、单事务） | SYNC §4 |
| T-15-2 | 实现服务端 `GET /sync/pull`（cursor 分页、payload 快照） | SYNC §5 |
| T-15-3 | 实现服务端 `GET /sync/bootstrap` | SYNC §7 |
| T-15-4 | 实现服务端冲突查询与解决端点 | SYNC §6.5 |
| T-15-5 | 实现服务端自动合并算法（字段分类 + LWW + 强一致字段拒合并） | SYNC §6.3 |
| T-15-6 | 实现 cursor 过期检测（返回 410） | PL-05 |
| T-15-7 | 实现客户端 `SyncEngine`：状态机、互斥、调度（防抖/定时/网络恢复） | SYNC §10/§12 |
| T-15-8 | 实现客户端 push 流程（折叠、分批、结果处理） | SYNC §4 |
| T-15-9 | 实现客户端 pull 流程（应用变更、游标推进、事务回滚） | SYNC §5 |
| T-15-10 | 实现客户端 bootstrap（清空重建 + 游标） | SYNC §7 |
| T-15-11 | 实现本地数据合并上传（登录时 300 条离线数据） | SYNC §8 |
| T-15-12 | 实现冲突中心 UI（对比视图 + 三种解决方式） | UI_COMPONENTS |
| T-15-13 | 实现同步状态展示（设置页 + 全局横幅） | SYNC §12 |
| T-15-14 | 实现令牌刷新注入（Dio 拦截器，401 自动刷新重试） | |
| T-15-15 | 编写同步集成测试（双客户端实例 + 真实后端） | SY-T1..T12 |
| T-15-16 | 实现 SyncRunner 的单实例锁与多窗口保护 | |

## 5. 允许修改范围

- `backend/app/api/v1/sync.py`、`backend/app/services/{sync_service,conflict_service}.py`、相关 schemas。
- `client/packages/ledger_data/lib/src/sync/**`、`client/apps/ledger_app/lib/application/sync/**`。
- `client/apps/ledger_app/lib/presentation/pages/settings/sync_*.dart`、`conflicts/**`。
- `tests/e2e/sync_*`。

## 6. 禁止修改范围

- 不得修改账务规则、业务写入逻辑（若需要，回到对应阶段）。
- 不得引入 WebSocket/推送服务（MVP 仅轮询/触发）。
- 不得改为物理删除传播。
- 不得跳过冲突直接覆盖（破坏数据完整性）。

## 7. 技术约束

1. push 批次单事务；任一失败整批回滚。
2. 客户端应用 pull 结果单事务，游标仅在成功后推进。
3. 强一致字段冲突必须人工介入（Q-07 结论）。
4. 服务端仲裁使用服务端时间戳，不信任客户端时钟。
5. 同步的 user_id 只来自令牌。
6. 单次请求 ≤ 200 op / ≤ 1MB。

## 8. 预期交付文件

```
backend/app/api/v1/sync.py
backend/app/services/{sync_service.py,conflict_service.py}
backend/app/schemas/sync.py
backend/tests/test_sync_push.py  test_sync_pull.py  test_sync_conflicts.py
client/packages/ledger_data/lib/src/sync/
  sync_engine.dart  sync_state_machine.dart  push_worker.dart  pull_worker.dart
  conflict_queue.dart  sync_scheduler.dart
client/apps/ledger_app/lib/presentation/pages/
  conflicts/{conflict_list_page,conflict_detail_page}.dart
  settings/sync_status_page.dart
tests/e2e/sync_{two_device,idempotency,conflict,offline,merge}_test.dart
```

## 9. 验收标准

1. SY-T1..SY-T12 全部通过。
2. 双端交替 200 条后数据哈希一致。
3. 重复推送 10 次不产生重复。
4. 断网 5 次中途恢复后一致。
5. 同时修改金额产生冲突记录，UI 可解决，解决后一致。
6. 删除传播到另一端（含转账级联手续费）。
7. 新设备 bootstrap 后与源设备一致。
8. 离线 300 条登录合并无重复。
9. 首页在同步完成后自动刷新（无需手动下拉）。
10. 冲突中心的三种解决方式均可用且幂等。

## 10. 测试要求

```bash
# 后端
cd backend && python -m pytest tests/test_sync_*.py -q
# 客户端
flutter test tests/e2e/sync_two_device_test.dart
# 端到端（需后端运行）
python -m pytest tests/../tests/e2e/ -q
```

同步测试需使用独立的测试数据库与隔离用户。

## 11. 人工确认事项

1. Q-06 Android 后台同步是否进 MVP。
2. Q-07 冲突策略最终确认。
3. 自动同步频率（5 分钟）是否合适。
4. 是否允许"跳过自身回放"优化。

## 12. 失败处理要求

- 若某 SY-T 用例无法通过：不得验收同步阶段；状态置 `BLOCKED`，列出用例与现象。
- 若发现数据丢失：立即停止，回滚至 PHASE-14 状态，记录根因。
- 若冲突导致阻塞用户：提供"全部按服务端保留"的批量操作，但必须留痕。

## 13. 阶段完成条件

1. 第 9 节全部满足。
2. SY-T1..T12 报告已附（逐条通过证据）。
3. PHASE_STATUS 更新，状态 REVIEW_REQUIRED。

## 14. 下一阶段交接要求

- 交接单需提供：同步流程图、状态机实现说明、冲突用例矩阵、已知边界。
- PHASE-17 以此为基础做端到端与故障注入测试。