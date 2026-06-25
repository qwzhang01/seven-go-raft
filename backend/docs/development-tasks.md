# 月下（Under Moonlight）后端开发任务清单

> 📅 创建：2026-06-19  
> 🎯 目标：将现有 MVP 骨架对齐到 [api-design.md](./api-design.md) 设计规范  
> 📊 依据：API 设计文档定义 34 个接口，现有实现 8 个基础接口，覆盖率 ~23.5%

---

## 进度总览

| 阶段 | 任务数 | ✅ 完成 | 🔲 未开始 | 完成率 |
|------|--------|---------|----------|--------|
| Phase 0: 基础设施 | 8 | 8 | 0 | 100% |
| Phase 1: 认证模块 | 5 | 5 | 0 | 100% |
| Phase 2: 用户模块 | 4 | 4 | 0 | 100% |
| Phase 3: 角色与场景模块 | 4 | 4 | 0 | 100% |
| Phase 4: 聊天会话模块 | 6 | 6 | 0 | 100% |
| Phase 5: 聊天消息模块 | 5 | 5 | 0 | 100% |
| Phase 6: 关系模块 | 5 | 5 | 0 | 100% |
| Phase 7: 记忆模块 | 4 | 4 | 0 | 100% |
| Phase 8: 订阅与支付模块 | 5 | 5 | 0 | 100% |
| Phase 9: 设置/反馈/推送模块 | 6 | 6 | 0 | 100% |
| **合计** | **52** | **52** | **0** | **100%** |

---

## Phase 0: 基础设施 — 统一响应格式 & 路由规范 & 错误码

> 🏗️ 所有后续开发依赖此阶段，**必须首先完成**

### T0-01 ✅ 统一响应封装类 `ApiResponse`（2026-06-19 完成）

- **文件**：`com.yuexia.dto.ApiResponse<T>`
- **要求**：
  ```java
  public class ApiResponse<T> {
      private int code;       // 0=成功，非0=业务错误码
      private String message; // "success" 或错误描述
      private T data;         // 业务数据
  }
  ```
- **配套**：
  - 静态工厂方法：`ok(data)`, `ok()`, `error(code, message)`, `error(ErrorCode)`
  - 分页封装：`ApiResponse<PageResult<T>>`，`PageResult` 含 `items/total/page/pageSize/hasMore`
- **验收**：所有 Controller 返回值从裸 Entity/Map 切换为 `ApiResponse<T>`

### T0-02 ✅ 业务错误码枚举 `ErrorCode`（2026-06-19 完成）

- **文件**：`com.yuexia.exception.ErrorCode`（enum）
- **要求**：对齐 api-design.md 附录 A
  | 枚举值 | code | HTTP 状态 | 说明 |
  |--------|------|-----------|------|
  | SUCCESS | 0 | 200 | 成功 |
  | CONTENT_MODERATION_FAILED | 40001 | 400 | 内容安全审核不通过 |
  | PARAM_VALIDATION_FAILED | 40002 | 400 | 请求参数校验失败 |
  | TOKEN_INVALID | 40101 | 401 | Token 无效或已过期 |
  | VERIFY_CODE_INVALID | 40102 | 400 | 验证码错误或已过期 |
  | PHONE_ALREADY_BOUND | 40103 | 400 | 手机号已绑定其他账号 |
  | CHAT_ROUNDS_INSUFFICIENT | 40301 | 403 | 聊天轮数不足 |
  | FREE_RELATION_LIMIT | 40302 | 403 | 免费用户关系上限 |
  | RELATION_ALREADY_EXISTS | 40303 | 403 | 已建立关系 |
  | MEMORY_ACCESS_DENIED | 40304 | 403 | 未建立关系无权访问记忆 |
  | SUBSCRIPTION_ALREADY_EXISTS | 40401 | 409 | 已有有效订阅 |
  | ORDER_CREATE_FAILED | 40402 | 500 | 订单创建失败 |
  | MESSAGE_QUOTA_EXCEEDED | 42901 | 429 | 今日消息上限 |
  | VERIFY_CODE_RATE_LIMIT | 42902 | 429 | 验证码发送过于频繁 |
  | LLM_CALL_FAILED | 50001 | 500 | AI 模型调用失败 |
  | THIRD_PARTY_ERROR | 50002 | 500 | 第三方服务异常 |
- **配套**：每个枚举含 `code`, `httpStatus`, `message` 字段

### T0-03 ✅ 自定义业务异常 `BusinessException`（2026-06-19 完成）

- **文件**：`com.yuexia.exception.BusinessException`
- **要求**：
  - 继承 `RuntimeException`
  - 构造参数：`ErrorCode` + 可选的 `detail`
  - 携带 HTTP 状态码
- **验收**：替代现有 `IllegalArgumentException` 的业务异常用法

### T0-04 ✅ 重构 `GlobalExceptionHandler`（2026-06-19 完成）

- **文件**：`com.yuexia.config.GlobalExceptionHandler`
- **要求**：
  - `BusinessException` → 提取 `ErrorCode` 构造 `ApiResponse`
  - `MethodArgumentNotValidException` → 返回 `40002` + 字段校验详情
  - `Exception` → 返回 `500` + 通用错误信息
  - 移除现有裸 `Map` 返回方式
- **验收**：所有异常响应统一为 `{"code":..., "message":..., "data":null}` 格式

### T0-05 ✅ RESTful 路由重构（2026-06-19 完成）

- **要求**：将现有 Controller 路径对齐到 api-design.md
  | 现有路径 | 新路径 | 说明 |
  |---------|--------|------|
  | `/api/characters` | `/v1/scenes/{sceneId}/characters` | 需加 sceneId 参数 |
  | `/api/characters/{id}` | `/v1/characters/{characterId}` | 路径微调 |
  | `/api/chat/message` | `/v1/chat/sessions/{sessionId}/messages` | 路径完全重写 |
  | `/api/chat/sessions` | `/v1/chat/sessions` | 路径微调 |
  | `/api/chat/messages/{sessionId}` | `/v1/chat/sessions/{sessionId}/messages` | 路径完全重写 |
  | `/api/relation/establish` | `/v1/relations` | RESTful 风格 |
  | `/api/relation/my` | `/v1/relations` | GET 方法 |
  | `/api/user/me` | `/v1/users/me` | 复数名词 |
- **注意**：路由重构后需同步更新前端 API 调用路径（或暂时保留旧路径做兼容）
- **验收**：所有接口路径符合 api-design.md 规范

### T0-06 ✅ 数据库表结构升级 — `users` 表（2026-06-19 完成）

- **文件**：`db/migration/V2__add_user_fields.sql`
- **新增字段**：
  ```sql
  ALTER TABLE users ADD COLUMN phone VARCHAR(20);
  ALTER TABLE users ADD COLUMN gender VARCHAR(16) DEFAULT 'unset';
  ALTER TABLE users ADD COLUMN birthday DATE;
  ALTER TABLE users ADD COLUMN bio VARCHAR(200);
  ALTER TABLE users ADD COLUMN has_password BOOLEAN NOT NULL DEFAULT FALSE;
  ALTER TABLE users ADD COLUMN wechat_bound BOOLEAN NOT NULL DEFAULT FALSE;
  ```
- **Entity 同步**：`User.java` 新增对应字段
- **验收**：`User` 实体与表结构一致，新字段可选（nullable）

### T0-07 ✅ 数据库表结构升级 — `chat_sessions` + `chat_messages`（2026-06-19 完成）

- **文件**：`db/migration/V3__add_session_and_message_fields.sql`
- **chat_sessions 新增字段**：
  ```sql
  ALTER TABLE chat_sessions ADD COLUMN scene_id BIGINT DEFAULT 1;
  ALTER TABLE chat_sessions ADD COLUMN scene_name VARCHAR(64);
  ALTER TABLE chat_sessions ADD COLUMN atmosphere TEXT;
  ALTER TABLE chat_sessions ADD COLUMN relation_status VARCHAR(32);
  ALTER TABLE chat_sessions ADD COLUMN custom_nickname VARCHAR(64);
  ALTER TABLE chat_sessions ADD COLUMN is_first_chat TINYINT(1) DEFAULT 1;
  ALTER TABLE chat_sessions ADD COLUMN can_establish_relation TINYINT(1) DEFAULT 0;
  ALTER TABLE chat_sessions ADD COLUMN message_count INTEGER DEFAULT 0;
  ALTER TABLE chat_sessions ADD COLUMN is_deleted TINYINT(1) DEFAULT 0;
  ```
- **chat_messages 新增字段**：
  ```sql
  ALTER TABLE chat_messages ADD COLUMN is_action TINYINT(1) DEFAULT 0;
  ALTER TABLE chat_messages ADD COLUMN is_regenerated TINYINT(1) DEFAULT 0;
  ALTER TABLE chat_messages ADD COLUMN status VARCHAR(16) DEFAULT 'sent';
  ALTER TABLE chat_messages ADD COLUMN original_message_id BIGINT;
  ALTER TABLE chat_messages ADD COLUMN report_reason VARCHAR(256);
  ALTER TABLE chat_messages ADD COLUMN is_deleted TINYINT(1) DEFAULT 0;
  ```
- **Entity 同步**：`ChatSession.java`、`ChatMessage.java` 新增对应字段
- **验收**：实体与表结构一致

### T0-08 ✅ 数据库表结构升级 — `subscriptions` + `memories` + 新表（2026-06-19 完成）

- **文件**：`db/migration/V4__add_subscription_and_others.sql`
- **subscriptions 新增字段**：
  ```sql
  ALTER TABLE subscriptions ADD COLUMN auto_renew TINYINT(1) DEFAULT 0;
  ALTER TABLE subscriptions ADD COLUMN order_id VARCHAR(64);
  ALTER TABLE subscriptions ADD COLUMN payment_method VARCHAR(16);
  ALTER TABLE subscriptions ADD COLUMN payment_params TEXT;
  ALTER TABLE subscriptions ADD COLUMN transaction_id VARCHAR(64);
  ALTER TABLE subscriptions ADD COLUMN is_deleted TINYINT(1) DEFAULT 0;
  ```
- **memories 新增字段**：
  ```sql
  ALTER TABLE memories ADD COLUMN category VARCHAR(32) DEFAULT '习惯';
  ALTER TABLE memories ADD COLUMN is_user_edited TINYINT(1) DEFAULT 0;
  ALTER TABLE memories ADD COLUMN is_deleted TINYINT(1) DEFAULT 0;
  ALTER TABLE memories ADD COLUMN updated_at TIMESTAMP;
  ```
- **新增表**：
  ```sql
  -- 用户设置表
  CREATE TABLE IF NOT EXISTS user_settings (
      id BIGINT NOT NULL AUTO_INCREMENT PRIMARY KEY,
      user_id BIGINT NOT NULL UNIQUE,
      notification_new_message TINYINT(1) DEFAULT 1,
      notification_character_proactive TINYINT(1) DEFAULT 1,
      notification_relationship_update TINYINT(1) DEFAULT 1,
      notification_marketing TINYINT(1) DEFAULT 0,
      quiet_hours_enabled TINYINT(1) DEFAULT 0,
      quiet_hours_start VARCHAR(5) DEFAULT '22:00',
      quiet_hours_end VARCHAR(5) DEFAULT '08:00',
      privacy_data_collection TINYINT(1) DEFAULT 1,
      privacy_personalized_recommendation TINYINT(1) DEFAULT 1,
      created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
      updated_at TIMESTAMP
  );

  -- 反馈表
  CREATE TABLE IF NOT EXISTS feedbacks (
      id BIGINT NOT NULL AUTO_INCREMENT PRIMARY KEY,
      user_id BIGINT NOT NULL,
      category VARCHAR(32) NOT NULL,
      content TEXT NOT NULL,
      contact VARCHAR(128),
      created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP
  );

  -- 推送 Token 表
  CREATE TABLE IF NOT EXISTS push_tokens (
      id BIGINT NOT NULL AUTO_INCREMENT PRIMARY KEY,
      user_id BIGINT NOT NULL,
      token VARCHAR(512) NOT NULL,
      platform VARCHAR(16) NOT NULL,
      device_id VARCHAR(128),
      created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
      updated_at TIMESTAMP,
      UNIQUE (user_id, device_id)
  );

  -- 场景表
  CREATE TABLE IF NOT EXISTS scenes (
      id BIGINT NOT NULL AUTO_INCREMENT PRIMARY KEY,
      name VARCHAR(64) NOT NULL,
      atmosphere TEXT,
      enabled TINYINT(1) DEFAULT 1,
      created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP
  );

  -- 角色状态文案池
  CREATE TABLE IF NOT EXISTS character_status_texts (
      id BIGINT NOT NULL AUTO_INCREMENT PRIMARY KEY,
      character_id BIGINT NOT NULL,
      relation_status VARCHAR(32) NOT NULL DEFAULT 'browsing',
      time_period VARCHAR(16) NOT NULL DEFAULT 'afternoon',
      status_text VARCHAR(256) NOT NULL,
      atmosphere_text TEXT,
      sort_order INTEGER DEFAULT 0
  );
  ```
- **Entity 同步**：新增 `UserSettings.java`, `Feedback.java`, `PushToken.java`, `Scene.java`, `CharacterStatusText.java`
- **验收**：所有新增表和字段可通过 MyBatis-Plus 正常 CRUD

---

## Phase 1: 认证模块 ✅（2026-06-19 完成）

> 🔴 **P0 优先级** — 核心流程，不做无法上线  
> 现有状态：完全缺失，`SecurityConfig` 全部放行 + `X-User-Id` Header 模拟

### T1-01 ✅ JWT 工具类 `JwtUtil`（2026-06-19 完成）

- **文件**：`com.yuexia.security.JwtUtil`
- **要求**：
  - `generateToken(userId)` → 生成 JWT Access Token（有效期 7 天）
  - `generateRefreshToken(userId)` → 生成 Refresh Token（有效期 30 天）
  - `validateToken(token)` → 验证 Token 有效性
  - `getUserIdFromToken(token)` → 从 Token 提取 userId
  - `isTokenExpired(token)` → 判断是否过期
- **配置**：使用 `app.security.jwt-secret` 和 `app.security.jwt-expiration-ms`
- **验收**：Token 生成/验证/提取逻辑通过单元测试

### T1-02 ✅ JWT 认证过滤器 `JwtAuthenticationFilter`（2026-06-19 完成）

- **文件**：`com.yuexia.security.JwtAuthenticationFilter`
- **要求**：
  - 从 `Authorization: Bearer <token>` 提取 JWT
  - 验证 Token → 设置 `SecurityContext` 认证信息
  - Token 无效/过期 → 返回 `40101` 错误
  - 白名单路径（`/v1/auth/**`）跳过认证
- **验收**：未携带 Token 访问受保护接口返回 401；携带有效 Token 正常访问

### T1-03 ✅ 重构 `SecurityConfig` — JWT 认证链路（2026-06-19 完成）

- **文件**：`com.yuexia.config.SecurityConfig`
- **要求**：
  - 移除全部放行配置
  - 加入 `JwtAuthenticationFilter`
  - 白名单：`/v1/auth/**`, `/v1/subscriptions/callback`
  - 其余路径需认证
  - 移除 `X-User-Id` Header 模拟逻辑
- **验收**：认证链路完整，未登录无法访问受保护接口

### T1-04 ✅ `AuthController` — 微信登录 + 手机号登录 + 验证码 + Token 刷新 + 登出（2026-06-19 完成）

- **文件**：`com.yuexia.controller.AuthController`
- **接口**：
  | 方法 | 路径 | 说明 |
  |------|------|------|
  | POST | `/v1/auth/wechat` | 微信一键登录 |
  | POST | `/v1/auth/phone` | 手机号登录/绑定 |
  | POST | `/v1/auth/verify-code` | 发送验证码 |
  | POST | `/v1/auth/refresh` | Token 刷新 |
  | POST | `/v1/auth/logout` | 登出 |
- **Service 层**：`AuthService` / `AuthServiceImpl`
- **核心逻辑**：
  - **微信登录**：code → 调微信 API 换 openid/unionid → 查/建用户 → 签发 JWT
  - **手机号登录**：验证码校验 → 查/建用户 → 签发 JWT
  - **验证码**：60 秒冷却 + 每日 5 次上限 + 5 分钟有效（Redis 存储）
  - **Token 刷新**：Refresh Token → 新 Access Token + 新 Refresh Token
  - **登出**：Token 加入 Redis 黑名单（TTL = Token 剩余有效期）
- **验收**：5 个接口均按 api-design.md 4.1~4.5 规范返回正确数据

### T1-05 ✅ Token 黑名单（Redis）（2026-06-19 完成）

- **文件**：`com.yuexia.security.TokenBlacklistService`
- **要求**：
  - `blacklist(token, ttlSeconds)` → 将 Token 加入 Redis 黑名单
  - `isBlacklisted(token)` → 检查 Token 是否在黑名单
  - TTL = Token 剩余有效期
- **验收**：登出后使用旧 Token 返回 `40101`

---

## Phase 2: 用户模块 ✅（2026-06-19 完成）

> 🟡 对齐 api-design.md 第五章  
> 现有状态：`GET /api/user/me` 只返回基础 User 实体，缺少个人资料字段和配额信息

### T2-01 ✅ 重构 `GET /v1/users/me` — 完整个人资料（2026-06-19 完成）

- **文件**：`com.yuexia.controller.UserController`
- **要求**：返回 api-design.md 5.1 定义的完整数据
  - 新增字段：`gender`, `birthday`, `bio`, `phone`(脱敏), `hasPassword`, `subscriptionTier`, `subscriptionExpiresAt`, `relationCount`
  - `messageQuota` 对象：`{dailyLimit, dailyUsed, unlimited}`
- **DTO**：新建 `UserProfileVO` 封装返回数据
- **验收**：返回值与 api-design.md 5.1 出参一致

### T2-02 ✅ `PUT /v1/users/me` — 更新个人资料（2026-06-19 完成）

- **文件**：`com.yuexia.controller.UserController`
- **入参**：`UpdateProfileRequest` — `nickname/gender/birthday/bio` 均可选
- **逻辑**：
  - 只更新传入的字段，未传入不变
  - 昵称敏感词检测
  - 简介敏感词检测
- **验收**：部分更新不覆盖未传字段；敏感词触发 `40001`

### T2-03 ✅ `POST /v1/users/me/avatar` — 上传头像（2026-06-19 完成）

- **文件**：`com.yuexia.controller.UserController`
- **入参**：`multipart/form-data`, file 字段
- **限制**：JPG/PNG/WEBP，最大 5MB
- **存储**：本地文件或对象存储（MVP 可先用本地 + 静态资源映射）
- **返回**：`{ "avatar": "https://cdn.yuexia.app/avatars/{userId}.jpg" }`
- **验收**：上传后 `GET /v1/users/me` 返回新头像 URL

### T2-04 ✅ 用户导出接口保留/调整（2026-06-19 完成）

- **现有**：`GET /api/user/export` 返回 String
- **决策**：保留此接口（api-design.md 未定义但属于合规需求），调整为 `GET /v1/users/me/export`
- **验收**：返回用户所有对话数据（JSON 格式）

---

## Phase 3: 角色与场景模块 ✅（2026-06-19 完成）

> 🟠 对齐 api-design.md 第六章  
> 现有状态：`GET /api/characters` 和 `GET /api/characters/{id}` 只返回基础角色实体

### T3-01 ✅ `GET /v1/scenes/:sceneId/characters` — 场景角色列表（2026-06-19 完成）

- **文件**：`com.yuexia.controller.SceneController`（新建）
- **要求**：
  - 返回场景信息：`{id, name, atmosphere}`
  - 返回角色列表，每个角色含：
    - 基础信息：`id, name, type, age, occupation, oneLiner, avatarColor, location`
    - 关系信息：`hasRelation`（查 user_character_relations）
    - 未读信息：`hasUnread`（查 chat_messages 或 chat_sessions）
    - 状态文案：`statusText`（查 character_status_texts）
    - 最近会话：`lastSessionId`
- **DTO**：`SceneCharactersVO`, `SceneVO`, `CharacterListItemVO`
- **验收**：返回值与 api-design.md 6.1 出参一致

### T3-02 ✅ 重构 `GET /v1/characters/:characterId` — 角色详情（档案）（2026-06-19 完成）

- **文件**：`com.yuexia.controller.CharacterController`
- **要求**：
  - 返回角色完整信息 + 背景故事
  - 已建立关系：返回 `relationStatus`, `customNickname`, `memories` 列表
  - 未建立关系：`memories` 为空
- **DTO**：`CharacterDetailVO`
- **验收**：返回值与 api-design.md 6.2 出参一致

### T3-03 ✅ `GET /v1/characters/:characterId/status` — 角色状态文案（2026-06-19 完成）

- **文件**：`com.yuexia.controller.CharacterController`
- **要求**：
  - 从 `character_status_texts` 表查询
  - 根据当前时间段（morning/afternoon/evening/night）和关系状态筛选
  - 返回：`{characterId, statusText, atmosphereText}`
- **验收**：返回值与 api-design.md 6.3 出参一致

### T3-04 ✅ 种子数据 — 场景表 + 角色状态文案（2026-06-19 完成）

- **文件**：`db/seed-v2.sql` 或 `db/migration/V5__seed_scenes_and_status_texts.sql`
- **内容**：
  - 插入默认场景（id=1, "三又咖啡馆"）
  - 为每个角色插入 4 个时段 × 2 种关系状态的 status_text
- **验收**：`GET /v1/scenes/1/characters` 可返回完整的 statusText

---

## Phase 4: 聊天会话模块 ✅（2026-06-19 完成）

> 🟠 对齐 api-design.md 第七章  
> 现有状态：仅有 `GET /api/chat/sessions` 返回基础会话列表

### T4-01 ✅ `POST /v1/chat/sessions` — 创建/获取会话（2026-06-19 完成）

- **文件**：`com.yuexia.controller.ChatSessionController`（新建，从 ChatController 拆分）
- **逻辑**：
  - 已有活跃会话 → 直接返回（`is_deleted=false`）
  - 无活跃会话 → 创建新会话
  - 首次聊天（`isFirstChat=true`）→ 自动发送角色 `firstMessage`
  - 更新关系状态：`browsing` → `chatting`
- **DTO**：`CreateSessionRequest`, `SessionVO`
- **验收**：返回值与 api-design.md 7.2 出参一致

### T4-02 ✅ 重构 `GET /v1/chat/sessions` — 会话列表（含角色信息 + 未读数）（2026-06-19 完成）

- **文件**：`com.yuexia.controller.ChatSessionController`
- **要求**：
  - 每个会话含：角色名/类型/颜色/职业/hasRelation/unreadCount/lastMessage/lastMessageAt
  - 分页：`{items, total, page, pageSize, hasMore}`
  - 按最近消息时间倒序，有未读消息优先
  - 过滤 `is_deleted=true` 的会话
- **DTO**：`SessionListItemVO`, `PageResult<SessionListItemVO>`
- **验收**：返回值与 api-design.md 7.1 出参一致

### T4-03 ✅ `GET /v1/chat/sessions/:sessionId` — 会话详情（2026-06-19 完成）

- **文件**：`com.yuexia.controller.ChatSessionController`
- **要求**：
  - 完整会话元信息：含角色详情、场景信息、关系状态、专属称呼
  - `canEstablishRelation`：聊天 ≥ 5 轮且未建立关系
  - `summary`：仅已建立关系时返回跨会话摘要
  - `atmosphere`：根据当前时间动态生成
  - `messageCount`：会话消息总数
- **DTO**：`SessionDetailVO`
- **验收**：返回值与 api-design.md 7.3 出参一致

### T4-04 ✅ `DELETE /v1/chat/sessions/:sessionId` — 删除会话（2026-06-19 完成）

- **文件**：`com.yuexia.controller.ChatSessionController`
- **逻辑**：
  - 软删除会话（`is_deleted=true`）+ 所有关联消息（`is_deleted=true`）
  - 已建立关系：记忆不受影响
  - 未建立关系：所有数据标记删除
  - 权限校验：只能删除自己的会话
- **验收**：删除后 `GET /v1/chat/sessions` 不再显示该会话

### T4-05 ✅ 未读消息计数逻辑（2026-06-19 完成）

- **要求**：
  - `chat_sessions` 新增 `unread_count` 字段（或独立表）
  - 发送 AI 回复时 `unread_count++`
  - 进入聊天页（获取消息历史时）清零
- **验收**：会话列表中 `unreadCount` 正确反映未读消息数

### T4-06 ✅ 会话消息计数 `message_count` 维护（2026-06-19 完成）

- **要求**：
  - 每次发送消息时 `message_count++`
  - `canEstablishRelation` 判断：`message_count >= 10`（5 轮 × 2 条）
- **验收**：聊天 5 轮后 `canEstablishRelation=true`

---

## Phase 5: 聊天消息模块 ✅（2026-06-19 完成）

> 🟠 对齐 api-design.md 第八章  
> 现有状态：`POST /api/chat/message` 和 `GET /api/chat/messages/{sessionId}` 基础实现

### T5-01 ✅ 重构 `POST /v1/chat/sessions/:sessionId/messages` — 发送消息（2026-06-19 完成）

- **文件**：`com.yuexia.controller.ChatMessageController`（新建，从 ChatController 拆分）
- **核心改动**：
  - 路径变更：从 `/api/chat/message` → `/v1/chat/sessions/{sessionId}/messages`
  - 入参变更：`{content, type}`（移除 characterId，从 session 获取）
  - 出参变更：返回 `{userMessage, assistantMessage, assistantMessage2?, quotaRemaining}`
  - AI 回复区分动作描述（`isAction=true`）和对话内容（`isAction=false`）
  - 仅用户消息计入配额（当前实现每次 +1 已正确）
  - 安全审核检测（`app.security.content-moderation.enabled`）
- **DTO**：`SendMessageRequest`, `SendMessageResponseVO`, `MessageVO`
- **验收**：返回值与 api-design.md 8.1 出参一致

### T5-02 ✅ 重构 `GET /v1/chat/sessions/:sessionId/messages` — 消息历史（2026-06-19 完成）

- **文件**：`com.yuexia.controller.ChatMessageController`
- **改动**：
  - 游标分页：`before` 参数（加载更早消息）
  - 新增 `hasMore` 标识
  - 消息新增 `isAction`, `isRegenerated`, `status` 字段
  - 进入聊天页时标记未读消息为已读
- **DTO**：`MessageHistoryVO`, `MessageVO`
- **验收**：返回值与 api-design.md 8.2 出参一致

### T5-03 ✅ `POST /v1/chat/sessions/:sessionId/messages/:messageId/regenerate` — 重新生成回复（2026-06-19 完成）

- **文件**：`com.yuexia.controller.ChatMessageController`
- **逻辑**：
  - 校验 `messageId` 是 `role=assistant` 的消息
  - 重新调用 LLM 生成回复
  - 原消息标记 `is_deleted=true`（软删除），保留历史
  - 新消息标记 `isRegenerated=true`, `originalMessageId=原消息ID`
  - 重新生成**不消耗**消息配额
- **验收**：返回值与 api-design.md 8.3 出参一致

### T5-04 ✅ `POST /v1/chat/sessions/:sessionId/messages/:messageId/report` — 举报消息（2026-06-19 完成）

- **文件**：`com.yuexia.controller.ChatMessageController`
- **逻辑**：
  - 入参：`{reason, detail}`
  - 记录到审核队列（可在 `chat_messages.report_reason` 字段或独立表）
  - 不删除消息，等待人工审核
  - reason 枚举：inappropriate/harmful/spam/other
- **验收**：返回 `{reportId}`

### T5-05 ✅ AI 回复多段拆分逻辑（action + dialogue）（2026-06-19 完成）

- **要求**：
  - AI 回复可能包含动作描述（`「...」`外的叙述部分）和对话内容（`「...」`内）
  - 需要解析 AI 回复，拆分为多条消息
  - 动作描述：`isAction=true`
  - 对话内容：`isAction=false`
  - 如果只有一种，则只返回 `assistantMessage`
- **实现位置**：`ChatServiceImpl` 或独立的 `MessageParser`
- **验收**：AI 回复正确拆分为动作 + 对话

---

## Phase 6: 关系模块 ✅（2026-06-19 完成）

> 🟠 对齐 api-design.md 第九章  
> 现有状态：`POST /api/relation/establish` 和 `GET /api/relation/my` 基础实现，缺少验证逻辑

### T6-01 ✅ 重构 `POST /v1/relations` — 建立关系（加前置验证）（2026-06-19 完成）

- **文件**：`com.yuexia.controller.RelationController`
- **核心改动**：
  - 新增聊天轮数验证：≥ 5 轮才能建立（否则 `40301`）
  - 新增免费用户关系上限检查：已有 1 个关系时返回 `40302`
  - 新增重复建立检查：已建立关系返回 `40303`
  - 新增 `customNickname` 参数（角色对用户的专属称呼）
  - 关系建立后生成 `specialMessage`（可先用模板，后期 LLM 生成）
  - 关系建立后：解锁记忆、更新关系状态
- **验收**：返回值与 api-design.md 9.1 出参一致；3 个错误码正确触发

### T6-02 ✅ 重构 `GET /v1/relations` — 我的关系列表（2026-06-19 完成）

- **文件**：`com.yuexia.controller.RelationController`
- **要求**：
  - 返回 `relations` 列表 + `maxFreeRelations` + `canEstablishMore`
  - 每个关系含：角色信息 + `intimacyLevel` + `lastMessage` + `lastMessageAt`
  - 按最近消息时间倒序
- **DTO**：`RelationListVO`, `RelationItemVO`
- **验收**：返回值与 api-design.md 9.2 出参一致

### T6-03 ✅ `GET /v1/relations/:characterId` — 关系详情（2026-06-19 完成）

- **文件**：`com.yuexia.controller.RelationController`
- **要求**：
  - 返回关系完整信息：`sessionCount`, `totalMessages`, `memories` 列表
  - 权限校验：只能查看自己的关系
- **DTO**：`RelationDetailVO`
- **验收**：返回值与 api-design.md 9.3 出参一致

### T6-04 ✅ `DELETE /v1/relations/:characterId` — 删除关系（2026-06-19 完成）

- **文件**：`com.yuexia.controller.RelationController`
- **逻辑**：
  - 软删除关系记录（`status=CANCELLED` 或 `is_deleted=true`）
  - 第 2/3 层记忆标记为「无关系关联」，保留 30 天
  - 不退还费用
  - 解除后角色回到 `chatting` 状态
- **验收**：删除后 `GET /v1/relations` 不再显示该关系

### T6-05 ✅ 关系状态自动流转逻辑（2026-06-19 完成）

- **要求**：
  - 用户在场景中看到角色 → `browsing`
  - 用户发送第一条消息 → `chatting`（在创建会话时自动更新）
  - 聊天 ≥ 5 轮 + 用户主动建立 → `established`
  - 未来 Phase 2 → `developing`
- **实现位置**：`RelationServiceImpl` 或 `ChatServiceImpl` 中联动
- **验收**：关系状态在各节点正确流转

---

## Phase 7: 记忆模块 ✅（2026-06-19 完成）

> 🟠 对齐 api-design.md 第十章  
> 现有状态：`GET /api/memory/{characterId}` 返回原始 memory 文本，缺少增删改

### T7-01 ✅ 重构 `GET /v1/memories/:characterId` — 角色对用户的记忆（2026-06-19 完成）

- **文件**：`com.yuexia.controller.MemoryController`（从 UserController 拆出）
- **要求**：
  - 仅已建立关系可访问（否则 `40304`）
  - 返回第 3 层记忆列表，按 `importance` 降序
  - 每条记忆含：`id, content, category, importance, createdAt, updatedAt`
  - `category` 对齐：称呼/习惯/事件/人物
- **DTO**：`MemoryListVO`, `MemoryItemVO`
- **验收**：返回值与 api-design.md 10.1 出参一致

### T7-02 ✅ `PUT /v1/memories/:characterId/:memoryId` — 更新记忆条目（2026-06-19 完成）

- **文件**：`com.yuexia.controller.MemoryController`
- **逻辑**：
  - 入参：`{content, category}`（均可选）
  - 标记为「用户编辑」（`is_user_edited=true`），优先级高于 AI 自动提取
  - 敏感词检测
  - 修改后下次对话注入更新后的记忆
- **DTO**：`UpdateMemoryRequest`, `MemoryItemVO`
- **验收**：返回值与 api-design.md 10.2 出参一致

### T7-03 ✅ `DELETE /v1/memories/:characterId/:memoryId` — 删除记忆条目（2026-06-19 完成）

- **文件**：`com.yuexia.controller.MemoryController`
- **逻辑**：
  - 软删除（`is_deleted=true`）
  - 删除后 AI 对话不再注入该条记忆
- **验收**：删除后 `GET /v1/memories/:characterId` 不再显示该记忆

### T7-04 ✅ 记忆系统 category 对齐（2026-06-19 完成）

- **要求**：
  - 现有 `memory_type`（SUMMARY/FACT/EVENT）→ 新增 `category`（称呼/习惯/事件/人物）
  - 两个字段并存：`memory_type` 用于 AI 内部分层，`category` 用于用户展示
  - `SUMMARY` → 不展示给用户（第 2 层记忆）
  - `FACT` → 映射为 `习惯` 或 `人物`
  - `EVENT` → 映射为 `事件`
  - `称呼` 由关系建立时自动生成
- **验收**：`GET /v1/memories` 的 category 字段使用中文分类

---

## Phase 8: 订阅与支付模块 ✅（2026-06-19 完成）

> 🟡 对齐 api-design.md 第十一章  
> 现有状态：完全缺失

### T8-01 ✅ `GET /v1/subscriptions/status` — 获取订阅状态（2026-06-19 完成）

- **文件**：`com.yuexia.controller.SubscriptionController`（新建）
- **要求**：
  - 付费用户：返回 `tier/planName/startedAt/expiresAt/autoRenew/daysRemaining/features`
  - 免费用户：额外返回 `quota`（dailyMessageLimit/dailyMessageUsed/maxFreeRelations）
  - `features` 对象：`unlimitedMessages/highQualityModel/unlimitedRelations/deepMemory/priorityResponse`
- **DTO**：`SubscriptionStatusVO`, `SubscriptionFeaturesVO`, `SubscriptionQuotaVO`
- **验收**：返回值与 api-design.md 11.1 出参一致

### T8-02 ✅ `POST /v1/subscriptions/orders` — 创建订阅订单（2026-06-19 完成）

- **文件**：`com.yuexia.controller.SubscriptionController`
- **逻辑**：
  - 套餐价格：monthly ¥29 / quarterly ¥69 / relation ¥6
  - 调用微信/支付宝预下单接口获取 `paymentParams`
  - 订单 15 分钟过期
  - 已有有效订阅返回 `40401`
- **DTO**：`CreateOrderRequest`, `OrderVO`
- **验收**：返回值与 api-design.md 11.2 出参一致

### T8-03 ✅ `POST /v1/subscriptions/callback` — 支付回调（2026-06-19 完成）

- **文件**：`com.yuexia.controller.SubscriptionController`
- **逻辑**：
  - 验证回调签名
  - 更新订单状态 → 更新 `subscriptions` 表
  - `monthly/quarterly`：设置到期时间
  - `relation`：标记关系费用已支付
  - 此接口无需认证（`SecurityConfig` 白名单）
- **验收**：支付成功后 `GET /v1/subscriptions/status` 返回最新状态

### T8-04 ✅ `DELETE /v1/subscriptions` — 取消订阅（2026-06-19 完成）

- **文件**：`com.yuexia.controller.SubscriptionController`
- **逻辑**：
  - 仅取消自动续费（`auto_renew=false`）
  - 当前周期内权益不变
  - 到期后降级为免费用户
- **验收**：取消后 `autoRenew=false`，到期前仍为付费用户

### T8-05 ✅ 订单表 & 订单管理（2026-06-19 完成）

- **文件**：`db/migration` 新增 `orders` 表
  ```sql
  CREATE TABLE IF NOT EXISTS orders (
      id BIGINT NOT NULL AUTO_INCREMENT PRIMARY KEY,
      user_id BIGINT NOT NULL,
      order_id VARCHAR(64) NOT NULL UNIQUE,
      plan_type VARCHAR(32) NOT NULL,
      amount INTEGER NOT NULL,
      payment_method VARCHAR(16),
      payment_params TEXT,
      transaction_id VARCHAR(64),
      status VARCHAR(16) NOT NULL DEFAULT 'PENDING',
      character_id BIGINT,
      created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
      paid_at TIMESTAMP,
      expired_at TIMESTAMP
  );
  ```
- **Service**- **Service**：`OrderService` / `OrderServiceImpl`
- **验收**：订单创建、支付、过期流程完整

---

## Phase 9: 设置 / 反馈 / 推送模块 ✅（2026-06-19 完成）

> 🟢 对齐 api-design.md 第十二~十四章  
> 现有状态：完全缺失

### T9-01 ✅ `GET /v1/settings` — 获取用户设置（2026-06-19 完成）

- **文件**：`com.yuexia.controller.SettingsController`（新建）
- **要求**：
  - 返回 `notifications/privacy/account` 三块
  - `account` 含：`hasPhone/phone/hasPassword/wechatBound`
  - 新用户自动创建默认设置记录
- **DTO**：`UserSettingsVO`, `NotificationSettingsVO`, `PrivacySettingsVO`, `AccountInfoVO`
- **验收**：返回值与 api-design.md 12.1 出参一致

### T9-02 ✅ `PUT /v1/settings/notifications` — 更新通知设置（2026-06-19 完成）

- **文件**：`com.yuexia.controller.SettingsController`
- **逻辑**：
  - 只更新传入的字段
  - `characterProactive` 控制角色主动联系功能
  - `quietHours` 控制免打扰时段
- **验收**：返回值与 api-design.md 12.2 出参一致

### T9-03 ✅ `PUT /v1/settings/privacy` — 更新隐私设置（2026-06-19 完成）

- **文件**：`com.yuexia.controller.SettingsController`
- **逻辑**：
  - `dataCollection=false` → 不收集行为数据
  - `personalizedRecommendation=false` → 不做个性化推荐
  - 记忆系统不受影响（核心功能）
- **验收**：返回值与 api-design.md 12.3 出参一致

### T9-04 ✅ `POST /v1/feedback` — 提交反馈（2026-06-19 完成）

- **文件**：`com.yuexia.controller.FeedbackController`（新建）
- **逻辑**：
  - 入参：`{category, content, contact?}`
  - 敏感词检测
  - `content_report` 优先处理
- **DTO**：`CreateFeedbackRequest`
- **验收**：返回 `{feedbackId}`

### T9-05 ✅ `POST /v1/push/tokens` — 注册推送 Token（2026-06-19 完成）

- **文件**：`com.yuexia.controller.PushController`（新建）
- **逻辑**：
  - 入参：`{token, platform, deviceId}`
  - 同一设备只保留最新 Token
  - 登出时解除关联
- **验收**：Token 存储正确，登出后清除

### T9-06 ✅ `UserSettings` Entity + Mapper + Service（2026-06-19 完成）

- **文件**：
  - `com.yuexia.entity.UserSettings`
  - `com.yuexia.mapper.UserSettingsMapper`
  - `com.yuexia.service.SettingsService` / `SettingsServiceImpl`
  - `com.yuexia.entity.Feedback` + `FeedbackMapper` + `FeedbackService`
  - `com.yuexia.entity.PushToken` + `PushTokenMapper` + `PushService`
- **验收**：所有 Entity/Mapper/Service 可正常 CRUD

---

## 附录：依赖关系图

```mermaid
graph LR
    T0-01 --> T0-04
    T0-02 --> T0-03 --> T0-04
    T0-05 --> T1-02
    T0-06 --> T2-01
    T0-07 --> T4-01
    T0-08 --> T8-01
    T0-08 --> T9-01

    T1-01 --> T1-02 --> T1-03 --> T1-04
    T1-01 --> T1-05

    T0-05 --> T3-01
    T0-07 --> T3-02
    T3-04 --> T3-01
    T3-04 --> T3-03

    T4-01 --> T5-01
    T4-05 --> T4-02
    T4-06 --> T6-01

    T5-01 --> T5-03
    T5-01 --> T5-05

    T6-01 --> T7-01
    T6-05 --> T6-01

    T8-05 --> T8-02
    T8-02 --> T8-03
```

---

## 备注

- ✅ = 已完成 | 🔲 = 未开始 | 🔄 = 进行中
- 完成每个 Task 后，将 `🔲` 替换为 `✅`，并在后面标注完成日期
- 示例：`### T0-01 ✅ 统一响应封装类（2026-06-20 完成）`
