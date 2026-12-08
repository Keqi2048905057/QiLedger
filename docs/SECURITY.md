# Ledger 安全设计（SECURITY）

| 项目 | 内容 |
| --- | --- |
| 版本 | v1.0（初稿，待 PHASE-13/16 评审） |
| 威胁模型 | 单用户个人财务数据；攻击面 = 公网 API + 客户端本地库 + 备份文件 |
| 关联 | ARCHITECTURE、API_SPEC 第 2 节、TEST_PLAN 第 8 节 |

---

## 1. 威胁模型

| 资产 | 价值 | 威胁 | 缓解 |
| --- | --- | --- | --- |
| 账号凭据 | 高 | 撞库、暴力破解、钓鱼 | Argon2id、限流、强密码策略、登录失败审计 |
| 令牌 | 高 | 泄露、重放、XSS 窃取（无 Web 端，风险低） | 短寿命 Access、旋转 Refresh、设备绑定、可撤销 |
| 财务数据 | 高 | 越权读取、横向 ID 探测 | 强制 user_id 过滤、跨用户返回 404 |
| 本地数据库 | 高 | 设备丢失、Root/越狱读取 | 安全存储令牌 + P1 全库加密（SQLCipher） |
| 备份/导出文件 | 高 | 明文泄露 | 摘要校验 + P1 加密备份 |
| 服务端密钥 | 极高 | 泄露导致令牌伪造 | 环境变量注入、不进仓库、定期轮换 |
| 日志 | 中 | 泄露金额/备注 | 结构化脱敏，禁止记录敏感字段 |

**明确不在威胁模型内**：国家级攻击者、供应链攻击、物理侧信道。MVP 不追求这些，但设计不得阻碍后续加固。

## 2. 认证

### 2.1 密码

| 项 | 规范 |
| --- | --- |
| 算法 | Argon2id（`argon2-cffi`），参数 memory 64MB / iterations 3 / parallelism 4（可配置） |
| 长度 | 最少 8 位，最多 128 位 |
| 复杂度 | 必须包含字母与数字（MVP 不强制特殊符号） |
| 存储 | 仅存哈希；迁移期保留 `password_algo` 字段便于升级 |
| 禁止 | 明文、可逆加密、MD5/SHA1 单独使用 |
| 修改 | 需验证旧密码 |

### 2.2 令牌

| 令牌 | 类型 | 寿命 | 存储 | 传输 |
| --- | --- | --- | --- | --- |
| Access Token | JWT（HS256 或 EdDSA，PHASE-13 定） | 15 分钟 | 内存（不落盘） | `Authorization: Bearer` |
| Refresh Token | 不透明随机串（32 字节 base64url） | 30 天 | 平台安全存储 | 请求体 |

Access Token 声明：`sub`(user_id)、`sid`(session)、`dev`(device_id)、`iat`、`exp`、`jti`、`typ=access`。

**Refresh 旋转**：每次刷新签发新 Refresh 并立即作废旧值（`replaced_by` 链）；检测到已作废 token 被使用 → 判定重放 → 撤销整条链（`TOKEN_REUSE_DETECTED`）。

### 2.3 会话

| 操作 | 效果 |
| --- | --- |
| 登出 | 撤销当前 session |
| 踢出设备 | 撤销该设备全部 session |
| 修改密码 | 撤销除当前外全部 session |
| 设备被标记 revoked | 后续请求返回 403 DEVICE_REVOKED |

## 3. 授权

| 规则 | 实现 |
| --- | --- |
| 所有业务查询强制 `user_id = current_user.id` | Repository 层统一注入，禁止由路由手工拼接 |
| 跨用户访问返回 404 | 不返回 403，避免存在性泄露 |
| 嵌套资源校验 | 交易引用账户/分类时必须校验归属同一用户 |
| 同步 push | 全部 op 逐条校验实体归属 |
| 管理员接口 | MVP 无（仅运维通过 DB 只读） |

## 4. 传输安全

1. HTTPS 强制；Nginx 仅开 443，80 跳转 443。
2. TLS 1.2+，优先 1.3，禁用弱套件；HSTS `max-age=31536000; includeSubDomains`。
3. 证书：生产 Let's Encrypt；开发自签（客户端需信任开发证书，不进入发布包）。
4. 请求体大小限制 2MB（Nginx `client_max_body_size`）。
5. 安全响应头：`X-Content-Type-Options: nosniff`、`X-Frame-Options: DENY`、`Referrer-Policy: no-referrer`。

## 5. 客户端本地安全

| 项 | MVP | P1 |
| --- | --- | --- |
| 令牌 | flutter_secure_storage（Android Keystore / Windows DPAPI） | 同 |
| 数据库 | 文件存放于私有目录；不进备份目录 | SQLCipher 全库加密 |
| 数据库密钥 | 预留 KeyProvider 接口 | Keystore/DPAPI 派生 + 随机盐 |
| 剪贴板 | 不复制金额/备注 | — |
| 截图保护 | 不做（不阻断用户） | 可选 FLAG_SECURE |
| 日志 | release 关闭 debug 日志；不写金额 | — |

## 6. 密钥管理

| 密钥 | 存放 | 轮换 |
| --- | --- | --- |
| JWT 签名密钥 | 环境变量 / `.env`（不入库） | 90 天；支持双密钥验证期 |
| 数据库口令 | 环境变量 | 变更需迁移脚本 |
| 备份加密密钥（P1） | 用户口令派生（Argon2id + AES-GCM） | 用户控制 |
| 第三方服务密钥 | 不引入（MVP 无第三方） | — |

**`.env` 规则**：仅 `.env.example` 入库；实际 `.env` 与 `deploy/env/*.env` 由 `.gitignore` 排除。

## 7. 数据保护与隐私

| 项 | 规范 |
| --- | --- |
| 日志 | 仅记录 request_id、user_id（哈希或截断）、endpoint、耗时、状态码；禁止记录 body |
| 审计 | 登录、登出、注册、同步批次、删除账号（不含金额） |
| 分析 SDK | 不引入 |
| 崩溃日志 | 本地保存，手动导出，脱敏 |
| 数据删除 | 账号删除为 30 天冷静期后彻底删除（P1） |
| 数据导出 | 仅本人可导，需二次确认 |

## 8. 备份与恢复安全

1. 备份文件包含 `schema_version`、`created_at`、`sha256` 摘要。
2. 恢复前校验摘要，失败即拒绝并保留原库。
3. 恢复过程：备份当前库到 `ledger.db.bak`，成功后才替换；失败回滚。
4. 备份文件默认不含令牌、不含密码。
5. P1：备份可选口令加密（AES-256-GCM，PBKDF2/Argon2id 派生密钥）。

## 9. 输入校验与注入防护

| 面 | 防护 |
| --- | --- |
| SQL | SQLAlchemy 参数化；客户端 Drift 参数化；禁止字符串拼接 SQL |
| 查询参数 enum | 白名单校验 |
| 排序字段 | 白名单映射 |
| 文件导入 | 大小上限 50MB、JSON 解析深度限制、字段白名单、逐条事务 |
| 金额 | 整数范围校验，拒绝科学计数法字符串 |
| 文本 | 长度限制（名称 ≤ 64、备注 ≤ 1000），去控制字符 |
| 正则 | 不使用用户输入构造正则 |

## 10. 速率限制与滥用防护

见 API_SPEC 第 6 节。实现方式：MVP 进程内滑动窗口（单实例足够）；P1 若多实例则使用 Redis。

## 11. 安全测试清单（PHASE-13/16/17 执行）

| ID | 用例 | 期望 |
| --- | --- | --- |
| SEC-01 | 用 A 的令牌访问 B 的资源 id | 404 |
| SEC-02 | 篡改 JWT payload | 401 |
| SEC-03 | 过期 Access | 401 TOKEN_EXPIRED，客户端刷新成功 |
| SEC-04 | 重放已作废 Refresh | 401 TOKEN_REUSE_DETECTED，整链撤销 |
| SEC-05 | 登录连续失败 6 次 | 429 或锁定提示 |
| SEC-06 | SQL 注入串 `' OR 1=1--` | 参数化处理，不生效 |
| SEC-07 | 超大请求体 5MB | 413 |
| SEC-08 | 备份文件篡改 1 字节 | 恢复被拒 |
| SEC-09 | 同步 payload 含未知字段 | 400 VALIDATION_ERROR |
| SEC-10 | 同步 payload 伪造 user_id | 被忽略，按令牌归属处理 |
| SEC-11 | 日志检查 | 不含金额、备注、令牌 |
| SEC-12 | 越权删除他人交易 | 404 |
| SEC-13 | 设备被踢出后请求 | 403 DEVICE_REVOKED |
| SEC-14 | 密码修改后旧 Access 仍在有效期 | 接受至过期（MVP）；P1 引入 token 版本号立即失效 |