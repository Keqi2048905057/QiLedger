# PHASE-16 安全、备份与导入导出

| 字段 | 内容 |
| --- | --- |
| 阶段编号 | PHASE-16 |
| 阶段名称 | 安全加固、备份恢复、导入导出 |
| 阶段类型 | 代码 |
| 前置依赖 | PHASE-11、PHASE-13 |
| 当前状态 | NOT_STARTED |

---

## 0. 开卷确认（AGENTS.md §0 强制）

| # | 动作 | 完成 |
| --- | --- | --- |
| 1 | 完整阅读 `AGENTS.md` | [ ] |
| 2 | 阅读 `management/PHASE_STATUS.md`（确认 11、13 为 COMPLETED） | [ ] |
| 3 | 阅读 `management/PHASE_DEPENDENCIES.md` | [ ] |
| 4 | 阅读本提示词 §3 全部"必读文档" | [ ] |
| 5 | 阅读 `docs/ARCHITECTURE.md` §6 依赖矩阵 | [ ] |
| 6 | 填写 `management/HANDOFF_TEMPLATE.md` 第 0 节 | [ ] |

## 1. 阶段目标

1. 实现数据主权能力：JSON/CSV 导出、JSON 导入、本地备份与恢复（含 SHA-256 摘要、WAL 安全备份）。
2. 实现安全加固：令牌安全存储落地、日志脱敏验证、输入校验强化、**导出/备份隐私风险提示**。
3. **D-06/D-07 要求**：数据库加密与加密备份为 **P1**；本阶段须基于 PHASE-09 的可行性结论决定是否落地，**不得声称未验证的能力已完成**。

## 2. 前置依赖

- PHASE-11 `COMPLETED`（交易数据完整，含还款）。
- PHASE-13 `COMPLETED`（认证与授权）。
- PHASE-09 的**加密可行性验证结论**（`writeups/phase-09/encryption_feasibility.md`）。

## 3. 必读文档

| 文档 | 关注章节 |
| --- | --- |
| `AGENTS.md` | §0、§8 安全规范、§11 文档更新规范 |
| `management/PHASE_STATUS.md` / `management/PHASE_DEPENDENCIES.md` / `management/DECISION_LOG.md` | 全文（D-06、D-07） |
| `docs/PRD.md` | FR-11（含 FR-11-6 风险提示、FR-11-7 P1 加密备份）、FR-12-4c 清除本地数据 |
| `docs/SECURITY.md` | §5 本地安全（§5.1 加密边界）、§8 备份恢复（WAL）、§9 输入校验、§11 测试清单 |
| `docs/DATABASE.md` | §1.3 迁移、§4.10 路径与 WAL 备份、§7.4 加密真实边界 |
| `docs/API_SPEC.md` | §3.7 导出导入 |
| `docs/TEST_PLAN.md` | §8 安全测试、§9.1 G5 |
| `docs/UI_UX_SPEC.md` | P17 设置 → 数据、§8 导出隐私文案 |

## 4. 详细执行任务

| 序号 | 任务 | 要点 |
| --- | --- | --- |
| T-16-1 | 实现导出 JSON（全量、含 `schema_version`、稳定字段顺序） | — |
| T-16-2 | 实现导出 CSV（UTF-8 BOM、金额两位小数 + 原始分列） | 中文不乱码 |
| T-16-3 | 实现导入 JSON：schema 校验、逐条校验、单事务、部分失败报告 | — |
| T-16-4 | 实现导入冲突策略（同 id 跳过/覆盖，可配置） | — |
| T-16-5 | 实现本地备份（**`VACUUM INTO`** + 元数据 + SHA-256） | **禁止直接复制 `.db`** |
| T-16-6 | 实现恢复（校验摘要 → 备份当前库 → 替换 → 失败回滚） | — |
| T-16-7 | 实现文件选择与保存（Android SAF / Windows 文件对话框） | 平台代码隔离 |
| T-16-8 | 实现令牌安全存储落地（Android Keystore / Windows DPAPI） | — |
| T-16-9 | 验证日志脱敏（客户端与服务端） | SEC-11 |
| T-16-10 | 强化导入输入校验（大小、深度、字段白名单、字符清洗） | SECURITY §9 |
| T-16-11 | 实现"清除本地数据"（二次确认 + 保留账号可选） | FR-12-4c |
| T-16-12 | **实现导出/备份隐私风险提示**（首次导出弹窗 + 设置页常驻说明） | **D-07 / FR-11-6** |
| T-16-13 | 基于 PHASE-09 结论：若 Windows 加密 PoC 通过则接入 SQLCipher + `KeyProvider`；否则**明确记录 P1 延期与残余风险** | D-06 |
| T-16-14 | 编写安全与往返测试（含 SEC-08/09/16/17/18/19） | — |
| T-16-15 | 编写恢复演练脚本（备份 → 修改 → 恢复 → 校验） | — |
| T-16-16 | 更新台账与 SECURITY 残余风险声明 | `management/*`、`docs/SECURITY.md` §5.1 |

## 5. 允许修改范围

- `client/apps/ledger_app/lib/data/{export,import,backup}/**`、`lib/platform/**`（文件选择、安全存储）。
- `client/apps/ledger_app/lib/presentation/pages/settings/{data_page,about_page}.dart`。
- `client/packages/ledger_data/lib/src/security/**`。
- `backend/app/services/export_service.py`、`backend/app/api/v1/export.py`。
- `client/apps/ledger_app/test/**`、`backend/tests/test_export.py`。

## 6. 禁止修改范围

- 不得修改账务计算与同步协议。
- 不得实现云端整库备份上传（MVP 不做云备份文件存储）。
- 不得引入第三方分析/云盘 SDK。
- 不得在未通过可行性验证的情况下声称"跨平台数据库加密已完成"（D-06）。

## 7. 技术约束

1. 导出格式必须带 `schema_version`，字段名与 DATABASE 一致。
2. 导入必须单事务；失败整体回滚。
3. 备份文件必须含 SHA-256；恢复前校验；**WAL 模式下必须用 `VACUUM INTO`**。
4. 恢复过程中原库必须保留副本（`ledger.db.bak`）。
5. 导出文件不得包含令牌、密码、设备密钥。
6. 加密为 P1 可选项；若启用必须保持性能（启动 ≤ +300ms）且必须通过恢复测试。
7. MVP 导出/备份文件**不加密**，UI 必须明确提示风险。

## 8. 预期交付文件

```
client/apps/ledger_app/lib/data/export/{json_exporter,csv_exporter}.dart
client/apps/ledger_app/lib/data/import/json_importer.dart
client/apps/ledger_app/lib/data/backup/{backup_service,restore_service,checksum,vacuum_into}.dart
client/apps/ledger_app/lib/platform/{file_picker_service,secure_storage_service}.dart
client/apps/ledger_app/lib/presentation/pages/settings/{data_page,about_page,privacy_notice_page}.dart
client/packages/ledger_data/lib/src/security/key_provider.dart
backend/app/services/export_service.py
backend/app/api/v1/export.py
client/apps/ledger_app/test/{export_import_roundtrip_test,backup_restore_test,secure_storage_test,privacy_notice_test}.dart
backend/tests/test_export.py
deploy/scripts/restore_drill.md
```

## 9. 验收标准

1. 导出 JSON → 清空 → 导入 → 数据语义等价（金额、时间锚点、关系全一致）。
2. 导出 CSV 在 Excel 中中文不乱码。
3. 备份 → 修改数据 → 恢复 → 回到备份时状态；**WAL 下最近事务不丢失**（SEC-16）。
4. 篡改备份文件 1 字节 → 恢复被拒且原库未损坏（SEC-08）。
5. 导入非法 JSON（缺字段/类型错/超深嵌套）→ 明确错误且库无变化。
6. 导入 5 万条 ≤ 30s，内存不飙升（流式解析）。
7. 令牌不出现在导出文件与日志中（SEC-11）。
8. 清除本地数据需二次确认，清除后可正常使用。
9. **首次导出前弹出隐私风险提示；设置页有常驻说明**（FR-11-6）。
10. 加密项：要么通过恢复测试并记录，要么明确标记 P1 延期 + 残余风险（D-06）。

## 10. 测试要求

```bash
cd client/apps/ledger_app && flutter test
cd client/apps/ledger_app && flutter test test/export_import_roundtrip_test.dart
cd client/apps/ledger_app && flutter test test/backup_restore_test.dart
cd client/apps/ledger_app && flutter test test/secure_storage_test.dart
cd client/apps/ledger_app && flutter test test/privacy_notice_test.dart
cd backend && python -m pytest tests/test_export.py -q
```

## 11. 人工确认事项

1. Q-04 / D-06：SQLCipher 是否在本阶段启用（取决于 PHASE-09 结论）。
2. D-07：加密备份是否进入 P1（当前建议 P1）。
3. 导入时同 id 冲突默认策略（建议跳过并报告）。
4. 导出是否包含已软删除记录（建议可选）。

## 12. 失败处理要求

- 若导入中断：事务回滚，库保持原状，记录错误。
- 若加密导致性能不可接受：回到不加密状态，记录并延期到 P1。
- 若平台文件选择器不可用：提供手动路径输入兜底（仅桌面）。
- 若 PHASE-09 判定 Windows 加密不可行：**必须**记录残余风险，不得虚报。

## 13. 阶段完成条件

1. §9 全部满足。
2. SEC-08/SEC-09/SEC-16/SEC-17/SEC-18/SEC-19 通过。
3. 恢复演练记录已附。
4. 测试命令已实际运行，输出入交接单。
5. PHASE_STATUS 更新。

## 14. 下一阶段交接要求

- 交接单需提供：导出格式说明（字段表）、备份文件结构、导入错误码、性能数据、**加密结论与残余风险**。
- PHASE-17 使用这些能力完成 G5 验收。
