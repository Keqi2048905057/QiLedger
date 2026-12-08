# Ledger 安全设计（SECURITY）

| 项目 | 内容 |
| --- | --- |
| 版本 | **v1.1（PHASE-00-R1 整改版）** |
| 威胁模型 | 单用户个人财务数据；攻击面 = 公网 API + 客户端本地库 + 备份/导出文件 |
| 关联 | ARCHITECTURE、API_SPEC §2、SYNC_PROTOCOL §11~§12、TEST_PLAN §8、DATABASE §7.4 |
| 整改依据 | 审查 D-06（加密 P1 + 验证要求）、D-07（备份加密）、E-05（服务器地址）、C 类（Refresh 并发） |

---

## 1. 威胁模型

| 资产 | 价值 | 威胁 | 缓解 |
| --- | --- | --- | --- |
| 账号凭据 | 高 | 撞库、暴力破解、钓鱼 | Argon2id、限流、强密码策略、失败审计 |
| 令牌 | 高 | 泄露、重放 | 短寿命 Access、旋转 Refresh、设备绑定、可撤销、并发刷新单飞 |
| 财务数据 | 高 | 越权读取、横向 ID 探测 | 强制 `user_id` 过滤、跨用户 404 |
| 本地数据库 | 高 | 设备丢失、他人登录同账号 | 令牌进安全存储；**数据库加密为 P1**，MVP 记录残余风险（§5） |
| 备份/导出文件 | 高 | 明文泄露 | 摘要校验 + **MVP 明示隐私风险**；加密备份 P1 |
| 服务端密钥 | 极高 | 泄露导致令牌伪造 | 环境变量注入、不入仓、定期轮换 |
| 日志 | 中 | 泄露金额/备注 | 结构化脱敏 |

**明确不在威胁模型内**：国家级攻击者、供应链攻击、物理侧信道、内存取证。

## 2. 认证

### 2.1 密码

| 项 | 规范 |
| --- | --- |
| 算法 | Argon2id（`argon2-cffi`），memory 64MB / iterations 3 / parallelism 4（可配置） |
| 长度 | 8–128 位 |
| 复杂度 | 必须含字母与数字（MVP 不强制特殊符号） |
| 存储 | 仅哈希；保留 `password_algo` 便于升级 |
| 禁止 | 明文、可逆加密、MD5/SHA1 单独使用 |
| 修改 | 需验证旧密码 |

### 2.2 令牌

| 令牌 | 类型 | 寿命 | 存储 | 传输 |
| --- | --- | --- | --- | --- |
| Access Token | JWT（HS256 或 EdDSA，PHASE-13 定） | 15 分钟 | 内存（不落盘） | `Authorization: Bearer` |
| Refresh Token | 不透明随机串（32 字节 base64url） | 30 天 | 平台安全存储 | 请求体 |

Access 声明：`sub`(user_id)、`sid`(session)、`dev`(device_id)、`iat`、`exp`、`jti`、`typ=access`。

**Refresh 旋转**：每次刷新签发新 Refresh 并作废旧值（`replaced_by` 链）；检测到已作废 token 被使用 → 判重放 → 撤销整条链（`TOKEN_REUSE_DETECTED`）。

**并发刷新（C 类前置解决）**：

| ID | 规则 |
| --- | --- |
| TK-01 | 同进程所有并发 401 共享**同一次**刷新（mutex / single-flight），避免旋转链竞态导致"自己把自己踢掉" |
| TK-02 | 刷新成功后挂起请求重放一次；仍 401 → `suspended` |
| TK-03 | `TOKEN_REUSE_DETECTED` → 清空本地令牌、`suspended`、提示重新登录，**不重试** |

### 2.3 会话

| 操作 | 效果 |
| --- | --- |
| 登出 | 撤销当前 session |
| 移除设备 | 撤销该设备全部 session（`DELETE /devices/{device_id}`） |
| 修改密码 | 撤销除当前外全部 session |
| 设备被标记 revoked | 后续请求 `403 DEVICE_REVOKED`；客户端保留本地数据（SYNC §11.5） |

## 3. 授权

| 规则 | 实现 |
| --- | --- |
| 所有业务查询强制 `user_id = current_user.id` | Repository 层统一注入 |
| 跨用户访问返回 404 | 不返回 403，避免存在性泄露 |
| 嵌套资源校验 | 交易引用账户/分类时校验归属同一用户 |
| 同步 push | 全部 op 逐条校验实体归属 |
| 管理员接口 | MVP 无 |

## 4. 传输安全

1. HTTPS 强制；Nginx 仅开 443，80 跳转 443。
2. TLS 1.2+，优先 1.3，禁用弱套件；HSTS `max-age=31536000; includeSubDomains`。
3. 证书：生产 Let's Encrypt；开发自签（不进发布包）。
4. 请求体大小限制 2MB。
5. 安全响应头：`X-Content-Type-Options: nosniff`、`X-Frame-Options: DENY`、`Referrer-Policy: no-referrer`。
6. **API 基址固定（E-05）**：MVP 客户端只使用编译期内置的 HTTPS 基址；用户不可配置任意地址。P1 开放自托管配置时必须强制 HTTPS + 证书校验。

## 5. 客户端本地安全（含 D-06 的诚实边界）

| 项 | MVP | P1 |
| --- | --- | --- |
| 令牌 | `flutter_secure_storage`（Android Keystore / Windows DPAPI） | 同 |
| 数据库 | 文件在应用私有目录；不进备份目录；Android `allowBackup=false` | SQLCipher 全库加密（**PHASE-09 先做可行性验证**） |
| 数据库密钥 | 预留 `KeyProvider` 接口 | Keystore/DPAPI 派生 + 随机盐 |
| Windows 单实例 | 命名互斥体 + `ledger.lock` 文件锁 | 同 |
| 剪贴板 | 不复制金额/备注 | — |
| 截图保护 | 不做 | 可选 `FLAG_SECURE` |
| 日志 | release 关闭 debug；不写金额 | — |

### 5.1 加密的真实强度与边界（D-06 强制诚实记录）

| 事实 | 影响 |
| --- | --- |
| Windows 端 SQLCipher 需要原生 `sqlcipher` DLL，与 Drift/`sqlite3` 版本耦合，**当前未验证** | MVP **不得**声称 Windows 已加密 |
| DPAPI 只保护密钥，不保护文件本身 | 强度 ≈ 当前 Windows 用户账户强度 |
| 全库加密后进程内存仍有明文金额 | 只防"离线窃取文件"，不防内存取证 |
| Android Keystore 有硬件背书（多数设备） | 强于 Windows DPAPI 的软件保护 |
| 备份/导出文件默认未加密 | 泄露即明文，必须 UI 提示（D-07） |

**MVP 残余风险声明（必须写入发布说明）**：Windows 端本地数据库为明文 SQLite；任何能登录该 Windows 账户（或以管理员权限读取 `%LOCALAPPDATA%`）的人都能读取全部账务数据。缓解：Windows 账户密码 + 设备不共享 + 导出文件由用户自行保管。

## 6. 密钥管理

| 密钥 | 存放 | 轮换 |
| --- | --- | --- |
| JWT 签名密钥 | 环境变量（不入库、不入仓） | 90 天；支持双密钥验证期 |
| 数据库口令 | 环境变量 | 变更需迁移脚本 |
| 备份加密密钥（P1） | 用户口令派生（Argon2id + AES-GCM） | 用户控制 |
| 第三方服务密钥 | 不引入（MVP 无第三方） | — |

**`.env` 规则**：仅 `.env.example` 入库；实际 `.env` 与 `deploy/env/*.env` 由 `.gitignore` 排除（已在仓库根 `.gitignore` 中落实）。

## 7. 数据保护与隐私

| 项 | 规范 |
| --- | --- |
| 日志 | 仅记录 request_id、user_id（截断）、endpoint、耗时、状态码；禁止记录 body |
| 审计 | 登录、登出、注册、同步批次、设备移除、账号删除（不含金额） |
| 分析 SDK | 不引入 |
| 崩溃日志 | 本地保存，手动导出，脱敏 |
| 账号删除 | 30 天冷静期后彻底删除（P1） |
| 数据导出 | 仅本人可导，需二次确认 + 风险提示 |

## 8. 备份与恢复安全

1. 备份文件包含 `schema_version`、`created_at`、`sha256` 摘要。
2. 恢复前校验摘要，失败拒绝并保留原库。
3. 恢复流程：备份当前库到 `ledger.db.bak` → 校验 → 替换 → 失败回滚。
4. **WAL 安全备份**：必须用 `VACUUM INTO` 或 `sqlite3_backup` API；禁止直接复制 `.db` 文件（会丢 WAL 中未 checkpoint 的事务）。
5. 备份文件不含令牌、不含密码。
6. **MVP**：备份/导出文件不加密，UI 必须提示隐私风险（D-07）。
7. **P1**：口令加密备份（AES-256-GCM，Argon2id 派生密钥），并提供**恢复测试**（篡改 1 字节被拒、错口令被拒、正确口令完整恢复）。

## 9. 输入校验与注入防护

| 面 | 防护 |
| --- | --- |
| SQL | SQLAlchemy / Drift 参数化；禁止字符串拼接 |
| 查询参数 enum | 白名单校验 |
| 排序字段 | 白名单映射 |
| 文件导入 | 大小 ≤ 50MB、JSON 深度限制、字段白名单、单事务 |
| 金额 | 整数范围校验，拒绝科学计数法 |
| 时间锚点 | 校验 `occurred_local_date` 与 `occurred_at + offset` 自洽（`TIME_ANCHOR_MISMATCH`） |
| 币种 | 只接受 `CNY`/`2`（`CURRENCY_NOT_SUPPORTED`） |
| 文本 | 名称 ≤ 64、备注 ≤ 1000，去控制字符 |
| 正则 | 不使用用户输入构造正则 |

## 10. 速率限制与滥用防护

见 API_SPEC §6。MVP 进程内滑动窗口；P1 多实例时用 Redis。

## 11. 安全测试清单（PHASE-13/16/17）

| ID | 用例 | 期望 |
| --- | --- | --- |
| SEC-01 | 用 A 的令牌访问 B 的资源 id | 404 |
| SEC-02 | 篡改 JWT payload | 401 |
| SEC-03 | 过期 Access | 401 `TOKEN_EXPIRED`，客户端刷新成功 |
| SEC-04 | 重放已作废 Refresh | 401 `TOKEN_REUSE_DETECTED`，整链撤销 |
| SEC-05 | 登录连续失败 6 次 | 429 或锁定提示 |
| SEC-06 | SQL 注入串 | 参数化，不生效 |
| SEC-07 | 超大请求体 5MB | 413 |
| SEC-08 | 备份文件篡改 1 字节 | 恢复被拒 |
| SEC-09 | 同步 payload 含未知字段 | 400 `VALIDATION_ERROR` |
| SEC-10 | 同步 payload 伪造 user_id | 被忽略，按令牌归属 |
| SEC-11 | 日志检查 | 不含金额、备注、令牌 |
| SEC-12 | 越权删除他人交易 | 404 |
| SEC-13 | 设备被移除后请求 | 403 `DEVICE_REVOKED` |
| SEC-14 | 密码修改后旧 Access 仍在有效期 | MVP 接受至过期；P1 引入 token 版本号立即失效 |
| **SEC-15** | **并发 401（10 个请求同时过期）** | 只触发 1 次 refresh，全部成功重放 |
| **SEC-16** | **WAL 模式下备份后恢复** | 备份包含最新已提交事务（`VACUUM INTO`） |
| **SEC-17** | **`occurred_local_date` 与 `occurred_at` 不自洽** | 400 `TIME_ANCHOR_MISMATCH` |
| **SEC-18** | **非 CNY 币种写入** | 400 `CURRENCY_NOT_SUPPORTED` |
| **SEC-19** | **同 `client_op_id` 不同 payload** | 409 `IDEMPOTENCY_MISMATCH` |