# PHASE-16 安全、备份与导入导出

| 字段 | 内容 |
| --- | --- |
| 阶段编号 | PHASE-16 |
| 阶段名称 | 安全加固、备份恢复、导入导出 |
| 阶段类型 | 代码 |
| 前置依赖 | PHASE-11、PHASE-13 COMPLETED |

---

## 1. 阶段目标

1. 实现数据主权能力：JSON/CSV 导出、JSON 导入、本地备份与恢复（含摘要校验）。
2. 实现安全加固：令牌安全存储落地、日志脱敏验证、输入校验强化。
3. 可选（Q-04）：本地数据库加密（SQLCipher）接入。

## 2. 前置依赖

- PHASE-11 `COMPLETED`（交易数据完整）。
- PHASE-13 `COMPLETED`（认证与授权）。

## 3. 必读文档

- `docs/PRD.md` FR-11、FR-12。
- `docs/SECURITY.md` §5 本地安全、§8 备份恢复、§9 输入校验、§11 测试清单。
- `docs/DATABASE.md` §1.3 迁移、schema_version。
- `docs/API_SPEC.md` §3.7 导出导入。
- `docs/TEST_PLAN.md` §8 安全测试。

## 4. 详细执行任务

| 序号 | 任务 | 要点 |
| --- | --- | --- |
| T-16-1 | 实现导出 JSON（全量、含 `schema_version`、稳定字段顺序） | |
| T-16-2 | 实现导出 CSV（UTF-8 BOM、金额为两位小数字符串 + 原始分） | |
| T-16-3 | 实现导入 JSON：schema 校验、逐条校验、单事务、部分失败报告 | |
| T-16-4 | 实现导入冲突策略（同 id 存在则跳过/覆盖，可配置） | |
| T-16-5 | 实现本地备份（复制数据库 + 元数据 + SHA-256） | |
| T-16-6 | 实现恢复（校验摘要 → 备份当前库 → 替换 → 失败回滚） | |
| T-16-7 | 实现文件选择与保存（Android SAF / Windows 文件对话框） | 平台代码隔离 |
| T-16-8 | 实现令牌安全存储落地（Android Keystore / Windows DPAPI） | |
| T-16-9 | 验证日志脱敏（客户端与服务端） | SEC-11 |
| T-16-10 | 强化导入输入校验（大小、深度、字段白名单、字符清洗） | SECURITY §9 |
| T-16-11 | 实现"清除本地数据"（二次确认 + 保留账号可选） | PRD FR-12-4 |
| T-16-12 | （可选）接入 SQLCipher 与 `KeyProvider` | Q-04 |
| T-16-13 | 编写安全与往返测试 | |

## 5. 允许修改范围

- `client/apps/ledger_app/lib/presentation/pages/settings/**`（数据相关）。
- `client/apps/ledger_app/lib/data/{export,import,backup}/**`。
- `client/apps/ledger_app/lib/platform/**`（文件选择器、安全存储）。
- `backend/app/services/export_service.py`、`backend/app/api/v1/export.py`。
- `client/packages/ledger_data/lib/src/security/**`。

## 6. 禁止修改范围

- 不得修改账务计算与同步协议。
- 不得实现云端整库备份上传（MVP 不做云备份文件存储）。
- 不得引入第三方分析/云盘 SDK。

## 7. 技术约束

1. 导出格式必须带 `schema_version`，且字段名与 DATABASE 一致。
2. 导入必须单事务；失败整体回滚。
3. 备份文件必须含 SHA-256；恢复前校验。
4. 恢复过程中原库必须保留副本（`ledger.db.bak`）。
5. 导出文件不得包含令牌、密码、设备密钥。
6. 加密为 P1 可选项，若启用必须保持性能（启动 ≤ +300ms）。

## 8. 预期交付文件

```
client/apps/ledger_app/lib/data/export/{json_exporter,csv_exporter}.dart
client/apps/ledger_app/lib/data/import/json_importer.dart
client/apps/ledger_app/lib/data/backup/{backup_service,restore_service,checksum}.dart
client/apps/ledger_app/lib/platform/{file_picker_service,secure_storage_service}.dart
client/apps/ledger_app/lib/presentation/pages/settings/{data_page,about_page}.dart
client/packages/ledger_data/lib/src/security/key_provider.dart
backend/app/services/export_service.py
backend/app/api/v1/export.py
test/{export_import_roundtrip_test,backup_restore_test,secure_storage_test}.dart
backend/tests/test_export.py
```

## 9. 验收标准

1. 导出 JSON → 清空 → 导入 → 数据语义等价（金额、时间、关系全部一致）。
2. 导出 CSV 在 Excel 中打开中文不乱码。
3. 备份 → 修改数据 → 恢复 → 回到备份时状态。
4. 篡改备份文件 1 字节 → 恢复被拒且原库未损坏。
5. 导入非法 JSON（缺字段/类型错/超深嵌套）→ 明确错误且库无变化。
6. 导入 5 万条记录 ≤ 30s，内存不飙升（流式解析）。
7. 令牌不出现在导出文件与日志中。
8. 清除本地数据需二次确认，清除后可正常使用。

## 10. 测试要求

```bash
flutter test test/export_import_roundtrip_test.dart test/backup_restore_test.dart
flutter test test/secure_storage_test.dart
cd backend && python -m pytest tests/test_export.py -q
```

## 11. 人工确认事项

1. Q-04 SQLCipher 是否在本阶段启用。
2. 导入时同 id 冲突的默认策略（建议跳过并报告）。
3. 导出是否包含已软删除记录（建议可选）。

## 12. 失败处理要求

- 若导入过程中断：事务回滚，库保持原状，记录错误。
- 若加密导致性能不可接受：回到不加密状态，记录并延期到 P1。
- 若平台文件选择器不可用：提供手动路径输入作为兜底（仅桌面）。

## 13. 阶段完成条件

1. 第 9 节全部满足。
2. 安全测试 SEC-08/SEC-09 通过。
3. PHASE_STATUS 更新。

## 14. 下一阶段交接要求

- 交接单需提供：导出格式说明（字段表）、备份文件结构、导入错误码、性能数据。
- PHASE-17 使用这些能力完成 G5 验收。