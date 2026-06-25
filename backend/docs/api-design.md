# 月下（Under Moonlight）后端接口设计文档

> **版本**：v1.0 — MVP  
> **基础路径**：`https://api.yuexia.app/v1`  
> **认证方式**：Bearer Token（JWT）  
> **数据格式**：JSON  
> 📅 创建：2026-06-19

---

## 目录

- [一、接口总览](#一接口总览)
- [二、接口逻辑关系图](#二接口逻辑关系图)
- [三、通用约定](#三通用约定)
- [四、认证模块](#四认证模块)
- [五、用户模块](#五用户模块)
- [六、角色与场景模块](#六角色与场景模块)
- [七、聊天会话模块](#七聊天会话模块)
- [八、聊天消息模块](#八聊天消息模块)
- [九、关系模块](#九关系模块)
- [十、记忆模块](#十记忆模块)
- [十一、订阅与支付模块](#十一订阅与支付模块)
- [十二、设置模块](#十二设置模块)
- [十三、反馈模块](#十三反馈模块)
- [十四、推送通知模块](#十四推送通知模块)
- [附录 A：错误码定义](#附录-a错误码定义)
- [附录 B：枚举值汇总](#附录-b枚举值汇总)

---

## 一、接口总览

| 模块 | 接口数 | 说明 |
|------|--------|------|
| 认证 | 4 | 微信登录、手机号登录、Token 刷新、登出 |
| 用户 | 3 | 获取/更新个人资料、上传头像 |
| 角色与场景 | 3 | 获取场景角色列表、获取角色详情、获取角色状态文案 |
| 聊天会话 | 4 | 会话列表、创建/获取会话、获取会话详情、删除会话 |
| 聊天消息 | 4 | 发送消息、获取消息历史、重新生成回复、举报消息 |
| 关系 | 4 | 建立关系、获取我的关系列表、获取关系详情、删除关系 |
| 记忆 | 3 | 获取角色对用户的记忆、更新记忆条目、删除记忆条目 |
| 订阅与支付 | 4 | 获取订阅状态、创建订阅订单、支付回调、取消订阅 |
| 设置 | 3 | 获取用户设置、更新通知设置、更新隐私设置 |
| 反馈 | 1 | 提交反馈 |
| 推送通知 | 1 | 注册推送 Token |
| **合计** | **34** | |

---

## 二、接口逻辑关系图

```mermaid
graph TD
    subgraph 认证层
        A1[POST /auth/wechat] --> A2[POST /auth/phone]
        A1 --> AT[JWT Token]
        A2 --> AT
        AT --> A3[POST /auth/refresh]
        AT --> A4[POST /auth/logout]
    end

    subgraph 场景入口
        AT --> B1[GET /scenes/:sceneId/characters]
        B1 --> B2[GET /characters/:characterId]
        B1 --> B3[GET /characters/:characterId/status]
    end

    subgraph 聊天流程
        B1 --> C1[POST /chat/sessions]
        C1 --> C2[GET /chat/sessions]
        C2 --> C3[GET /chat/sessions/:sessionId]
        C1 --> D1[POST /chat/sessions/:sessionId/messages]
        D1 --> D2[GET /chat/sessions/:sessionId/messages]
        D1 --> D3[POST /chat/sessions/:sessionId/messages/:messageId/regenerate]
        D1 --> D4[POST /chat/sessions/:sessionId/messages/:messageId/report]
        C3 --> C4[DELETE /chat/sessions/:sessionId]
    end

    subgraph 关系系统
        D1 -->|聊天≥5轮| E1[POST /relations]
        E1 --> E2[GET /relations]
        E2 --> E3[GET /relations/:characterId]
        E1 -->|解锁记忆| F1[GET /memories/:characterId]
        E3 --> E4[DELETE /relations/:characterId]
    end

    subgraph 记忆系统
        F1 --> F2[PUT /memories/:characterId/:memoryId]
        F1 --> F3[DELETE /memories/:characterId/:memoryId]
    end

    subgraph 用户与设置
        AT --> G1[GET /users/me]
        G1 --> G2[PUT /users/me]
        G1 --> G3[POST /users/me/avatar]
        AT --> H1[GET /settings]
        H1 --> H2[PUT /settings/notifications]
        H1 --> H3[PUT /settings/privacy]
    end

    subgraph 订阅支付
        AT --> I1[GET /subscriptions/status]
        I1 --> I2[POST /subscriptions/orders]
        I2 --> I3[POST /subscriptions/callback]
        I1 --> I4[DELETE /subscriptions]
    end

    subgraph 反馈与推送
        AT --> J1[POST /feedback]
        AT --> K1[POST /push/tokens]
    end
```

### 核心业务流程

```mermaid
sequenceDiagram
    participant U as 用户
    participant A as App
    participant S as 后端
    participant L as LLM

    %% 登录
    U->>A: 打开 App
    A->>S: POST /auth/wechat (code)
    S-->>A: { token, user }
    A->>A: 存储 Token

    %% 进入广场
    U->>A: 点击广场
    A->>S: GET /scenes/1/characters
    S-->>A: [角色列表 + 状态文案]

    %% 开始聊天
    U->>A: 点击「开始聊天」
    A->>S: POST /chat/sessions { characterId }
    S-->>A: { session }
    A->>S: POST /chat/sessions/:id/messages { content }
    S->>L: 构建 Prompt (角色卡 + 记忆 + 关系状态)
    L-->>S: AI 回复
    S-->>A: { userMessage, assistantMessage }

    %% 建立关系
    Note over U,A: 聊天 ≥ 5 轮后
    U->>A: 点击「建立关系」
    A->>S: POST /relations { characterId }
    S-->>A: { relation }
    Note over S: 解锁记忆、专属称呼

    %% 订阅
    U->>A: 点击「升级会员」
    A->>S: POST /subscriptions/orders { planType }
    S-->>A: { paymentParams }
    Note over U,A: 支付完成
    S->>S: 支付回调更新订阅状态
```

---

## 三、通用约定

### 3.1 请求头

| Header | 必填 | 说明 |
|--------|------|------|
| `Authorization` | 是（除登录接口外） | `Bearer <JWT Token>` |
| `Content-Type` | 是 | `application/json` |
| `Accept` | 否 | `application/json` |
| `X-Device-Id` | 否 | 设备唯一标识，用于风控 |
| `X-App-Version` | 否 | App 版本号，如 `1.0.0` |

### 3.2 统一响应格式

**成功响应**：

```json
{
  "code": 0,
  "message": "success",
  "data": { ... }
}
```

**分页响应**：

```json
{
  "code": 0,
  "message": "success",
  "data": {
    "items": [ ... ],
    "total": 100,
    "page": 1,
    "pageSize": 20,
    "hasMore": true
  }
}
```

**错误响应**：

```json
{
  "code": 40101,
  "message": "Token 已过期",
  "data": null
}
```

### 3.3 分页参数

所有列表接口支持以下 query 参数：

| 参数 | 类型 | 默认值 | 说明 |
|------|------|--------|------|
| `page` | int | 1 | 页码，从 1 开始 |
| `pageSize` | int | 20 | 每页条数，最大 50 |

### 3.4 时间格式

- 请求/响应中的时间字段统一使用 ISO 8601 格式：`2026-06-19T11:03:07+08:00`
- 数据库存储使用 UTC，响应时转换为 `+08:00`

---

## 四、认证模块

### 4.1 微信一键登录

```
POST /auth/wechat
```

**触发场景**：用户在登录页点击「微信一键登录」

**入参**：

```json
{
  "code": "string",          // 微信授权 code
  "deviceId": "string"       // 设备标识（可选）
}
```

**出参**：

```json
{
  "code": 0,
  "data": {
    "token": "eyJhbGci...",
    "refreshToken": "dGhpcyBp...",
    "expiresIn": 604800,         // Token 有效期（秒）
    "isNewUser": true,           // 是否新用户
    "user": {
      "id": 1,
      "nickname": "微信用户_x7k2",
      "avatar": "https://...",
      "phone": null,             // 未绑定手机号时为 null
      "subscriptionTier": "free",
      "createdAt": "2026-06-19T11:03:07+08:00"
    }
  }
}
```

**业务逻辑**：
1. 用 `code` 调用微信 API 换取 `openid` + `unionid`
2. 查找 `users` 表，存在则登录，不存在则创建新用户
3. 新用户自动生成默认昵称（`微信用户_` + 4位随机字符）
4. 生成 JWT Token 和 Refresh Token

---

### 4.2 手机号登录（绑定）

```
POST /auth/phone
```

**触发场景**：用户在手机绑定页输入手机号 + 验证码

**入参**：

```json
{
  "phone": "13800138000",
  "verifyCode": "123456",
  "bindMode": true              // true=绑定手机号，false=手机号登录
}
```

**出参**：

```json
{
  "code": 0,
  "data": {
    "token": "eyJhbGci...",
    "refreshToken": "dGhpcyBp...",
    "expiresIn": 604800,
    "isNewUser": false,
    "user": {
      "id": 1,
      "nickname": "小鹿",
      "avatar": "https://...",
      "phone": "138****8000",
      "subscriptionTier": "monthly",
      "createdAt": "2026-06-19T11:03:07+08:00"
    }
  }
}
```

**业务逻辑**：
1. 验证验证码是否正确且未过期
2. `bindMode=true`：将手机号绑定到当前登录用户（需 Token）
3. `bindMode=false`：用手机号登录，已有账号直接登录，无则注册
4. 同一手机号不可绑定多个账号

**错误码**：
- `40102` — 验证码错误或已过期
- `40103` — 该手机号已绑定其他账号

---

### 4.3 发送验证码

```
POST /auth/verify-code
```

**触发场景**：用户在手机绑定页点击「获取验证码」

**入参**：

```json
{
  "phone": "13800138000",
  "type": "bind"           // bind=绑定, login=登录
}
```

**出参**：

```json
{
  "code": 0,
  "data": {
    "cooldown": 60          // 冷却时间（秒）
  }
}
```

**业务逻辑**：
1. 校验手机号格式
2. 同一手机号 60 秒内不可重发
3. 同一手机号每天最多发送 5 次
4. 验证码 5 分钟内有效

---

### 4.4 Token 刷新

```
POST /auth/refresh
```

**触发场景**：Token 过期时自动调用

**入参**：

```json
{
  "refreshToken": "dGhpcyBp..."
}
```

**出参**：

```json
{
  "code": 0,
  "data": {
    "token": "eyJhbGci...",
    "refreshToken": "bmV3IHJl...",
    "expiresIn": 604800
  }
}
```

---

### 4.5 登出

```
POST /auth/logout
```

**触发场景**：用户在设置页点击「退出登录」

**入参**：无

**出参**：

```json
{
  "code": 0,
  "data": null
}
```

**业务逻辑**：
1. 将当前 Token 加入黑名单（Redis TTL = Token 剩余有效期）
2. 清除推送 Token 关联

---

## 五、用户模块

### 5.1 获取个人资料

```
GET /users/me
```

**触发场景**：进入「我的」页面、编辑资料页

**入参**：无

**出参**：

```json
{
  "code": 0,
  "data": {
    "id": 1,
    "nickname": "小鹿",
    "avatar": "https://cdn.yuexia.app/avatars/1.jpg",
    "gender": "female",
    "birthday": "1998-06-15",
    "bio": "喜欢咖啡和月光",
    "phone": "138****8000",
    "hasPassword": false,
    "subscriptionTier": "monthly",
    "subscriptionExpiresAt": "2026-07-19T00:00:00+08:00",
    "relationCount": 2,
    "messageQuota": {
      "dailyLimit": 30,
      "dailyUsed": 12,
      "unlimited": false
    },
    "createdAt": "2026-06-01T10:00:00+08:00"
  }
}
```

---

### 5.2 更新个人资料

```
PUT /users/me
```

**触发场景**：用户在编辑资料页修改昵称/性别/生日/简介

**入参**：

```json
{
  "nickname": "小鹿",           // 可选，2-20 字符
  "gender": "female",           // 可选，male/female/other/unset
  "birthday": "1998-06-15",     // 可选，YYYY-MM-DD
  "bio": "喜欢咖啡和月光"        // 可选，最长 200 字
}
```

**出参**：

```json
{
  "code": 0,
  "data": {
    "id": 1,
    "nickname": "小鹿",
    "avatar": "https://cdn.yuexia.app/avatars/1.jpg",
    "gender": "female",
    "birthday": "1998-06-15",
    "bio": "喜欢咖啡和月光",
    "phone": "138****8000"
  }
}
```

**业务逻辑**：
1. 只更新传入的字段，未传入的字段不变
2. 昵称敏感词检测
3. 简介敏感词检测

---

### 5.3 上传头像

```
POST /users/me/avatar
```

**触发场景**：用户在编辑资料页更换头像

**入参**：`multipart/form-data`

| 字段 | 类型 | 必填 | 说明 |
|------|------|------|------|
| `file` | File | 是 | 图片文件，支持 JPG/PNG/WEBP |
| | | | 最大 5MB，建议 200×200 以上 |

**出参**：

```json
{
  "code": 0,
  "data": {
    "avatar": "https://cdn.yuexia.app/avatars/1.jpg"
  }
}
```

---

## 六、角色与场景模块

### 6.1 获取场景角色列表

```
GET /scenes/:sceneId/characters
```

**触发场景**：进入广场页（首页 Tab 2）

**入参**：

| 参数 | 位置 | 类型 | 必填 | 说明 |
|------|------|------|------|------|
| `sceneId` | path | int | 是 | 场景 ID，MVP 固定为 1 |

**出参**：

```json
{
  "code": 0,
  "data": {
    "scene": {
      "id": 1,
      "name": "三又咖啡馆",
      "atmosphere": "午后，阳光透过百叶窗照进三又咖啡馆。咖啡机在身后冒着蒸汽。"
    },
    "characters": [
      {
        "id": 1,
        "name": "纪深",
        "type": "BARISTA",
        "age": 28,
        "occupation": "月下咖啡馆 咖啡师",
        "oneLiner": "话不多，但记得你上次喝的是什么",
        "avatarColor": "0xFF6B4E3D",
        "location": "月下咖啡馆 · 吧台",
        "statusText": "正在手冲，水柱匀速绕圈",
        "hasRelation": true,
        "hasUnread": true,
        "lastSessionId": 15
      },
      {
        "id": 2,
        "name": "鹿鸣",
        "type": "MUSICIAN",
        "age": 24,
        "occupation": "月下咖啡馆 驻唱",
        "oneLiner": "他会嫌你烦，但你没来会多弹一首慢歌",
        "avatarColor": "0xFF5A6A7A",
        "location": "月下咖啡馆 · 窗边小舞台",
        "statusText": "吉他搁在膝上，低头调弦",
        "hasRelation": false,
        "hasUnread": false,
        "lastSessionId": 16
      }
    ]
  }
}
```

**业务逻辑**：
1. 返回该场景下所有角色 + 关联的状态文案
2. `hasRelation` 根据当前用户的关系表查询
3. `hasUnread` 根据当前用户的未读消息数判断
4. `statusText` 根据时间/天气/关系状态动态生成

---

### 6.2 获取角色详情（档案）

```
GET /characters/:characterId
```

**触发场景**：点击「角色档案」按钮，进入角色档案页

**入参**：

| 参数 | 位置 | 类型 | 必填 | 说明 |
|------|------|------|------|------|
| `characterId` | path | int | 是 | 角色 ID |

**出参**：

```json
{
  "code": 0,
  "data": {
    "id": 1,
    "name": "纪深",
    "type": "BARISTA",
    "age": 28,
    "occupation": "月下咖啡馆 咖啡师",
    "oneLiner": "话不多，但记得你上次喝的是什么",
    "backgroundStory": "之前在星级酒店咖啡厅工作...",
    "avatarColor": "0xFF6B4E3D",
    "location": "月下咖啡馆 · 吧台",
    "firstMessage": "他从手冲壶上抬起头...",
    "hasRelation": true,
    "relationStatus": "established",
    "customNickname": "焦糖",
    "memories": [
      {
        "id": "1",
        "content": "叫你「焦糖」",
        "category": "称呼"
      },
      {
        "id": "2",
        "content": "你通常下午3点来",
        "category": "习惯"
      }
    ]
  }
}
```

**业务逻辑**：
1. 返回角色完整信息 + 背景故事
2. 如果已建立关系，返回记忆列表
3. 如果未建立关系，`memories` 为空

---

### 6.3 获取角色状态文案

```
GET /characters/:characterId/status
```

**触发场景**：广场页角色卡片上显示当前状态

**入参**：

| 参数 | 位置 | 类型 | 必填 | 说明 |
|------|------|------|------|------|
| `characterId` | path | int | 是 | 角色 ID |

**出参**：

```json
{
  "code": 0,
  "data": {
    "characterId": 1,
    "statusText": "正在手冲，水柱匀速绕圈",
    "atmosphereText": "午后阳光透过百叶窗，咖啡机在身后冒着蒸汽。"
  }
}
```

**业务逻辑**：
1. 根据当前时间/天气/关系状态动态选择状态文案
2. 不同关系状态文案不同（陌生人 vs 已建立关系）

---

## 七、聊天会话模块

### 7.1 获取会话列表

```
GET /chat/sessions
```

**触发场景**：进入首页 Tab 1（聊天列表）

**入参**：通用分页参数

**出参**：

```json
{
  "code": 0,
  "data": {
    "items": [
      {
        "id": 15,
        "characterId": 1,
        "characterName": "纪深",
        "characterType": "BARISTA",
        "characterAvatarColor": "0xFF6B4E3D",
        "characterOccupation": "月下咖啡馆 咖啡师",
        "hasRelation": true,
        "unreadCount": 2,
        "lastMessage": "「今天有支新豆子想给你试」",
        "lastMessageAt": "2026-06-19T11:01:00+08:00"
      }
    ],
    "total": 4,
    "page": 1,
    "pageSize": 20,
    "hasMore": false
  }
}
```

**业务逻辑**：
1. 按最近消息时间倒序排列
2. 有未读消息的会话排在最前
3. 已建立关系的会话有标识

---

### 7.2 创建/获取会话

```
POST /chat/sessions
```

**触发场景**：用户在广场页点击「开始聊天」或「继续聊天」

**入参**：

```json
{
  "characterId": 1
}
```

**出参**：

```json
{
  "code": 0,
  "data": {
    "id": 15,
    "characterId": 1,
    "characterName": "纪深",
    "characterType": "BARISTA",
    "sceneId": 1,
    "relationStatus": "established",
    "startedAt": "2026-06-19T10:00:00+08:00",
    "lastMessageAt": "2026-06-19T11:01:00+08:00",
    "isFirstChat": false
  }
}
```

**业务逻辑**：
1. 如果该用户和该角色已有活跃会话，直接返回已有会话
2. 如果没有活跃会话，创建新会话
3. 首次聊天时（`isFirstChat=true`），自动发送角色的 `firstMessage`
4. 更新关系状态：如果当前是 `browsing`，更新为 `chatting`

---

### 7.3 获取会话详情

```
GET /chat/sessions/:sessionId
```

**触发场景**：进入聊天页时获取会话元信息

**入参**：

| 参数 | 位置 | 类型 | 必填 | 说明 |
|------|------|------|------|------|
| `sessionId` | path | int | 是 | 会话 ID |

**出参**：

```json
{
  "code": 0,
  "data": {
    "id": 15,
    "characterId": 1,
    "characterName": "纪深",
    "characterType": "BARISTA",
    "characterAvatarColor": "0xFF6B4E3D",
    "characterOccupation": "月下咖啡馆 咖啡师",
    "sceneId": 1,
    "sceneName": "三又咖啡馆",
    "atmosphere": "午后，阳光透过百叶窗...",
    "relationStatus": "established",
    "customNickname": "焦糖",
    "summary": "上次聊到加班的事，他说你老板姓张...",
    "startedAt": "2026-06-19T10:00:00+08:00",
    "lastMessageAt": "2026-06-19T11:01:00+08:00",
    "messageCount": 24,
    "canEstablishRelation": false,
    "hasRelation": true
  }
}
```

**业务逻辑**：
1. `canEstablishRelation`：聊天 ≥ 5 轮且未建立关系时为 `true`
2. `summary`：仅已建立关系时返回跨会话摘要（第 2 层记忆）
3. `atmosphere` 根据当前时间动态生成

---

### 7.4 删除会话

```
DELETE /chat/sessions/:sessionId
```

**触发场景**：用户在聊天页长按菜单选择「清空聊天」

**入参**：

| 参数 | 位置 | 类型 | 必填 | 说明 |
|------|------|------|------|------|
| `sessionId` | path | int | 是 | 会话 ID |

**出参**：

```json
{
  "code": 0,
  "data": null
}
```

**业务逻辑**：
1. 软删除会话及其所有消息
2. 已建立关系的用户，记忆（第 2/3 层）不受影响
3. 未建立关系的用户，所有数据清除

---

## 八、聊天消息模块

### 8.1 发送消息

```
POST /chat/sessions/:sessionId/messages
```

**触发场景**：用户在聊天页发送消息

**入参**：

```json
{
  "content": "随便，你调什么我喝什么",
  "type": "text"               // 目前仅支持 text
}
```

**出参**：

```json
{
  "code": 0,
  "data": {
    "userMessage": {
      "id": "m101",
      "sessionId": 15,
      "role": "user",
      "content": "随便，你调什么我喝什么",
      "timestamp": "2026-06-19T11:03:00+08:00",
      "status": "sent"
    },
    "assistantMessage": {
      "id": "m102",
      "sessionId": 15,
      "role": "assistant",
      "content": "他把磨豆机调慢了一档。",
      "timestamp": "2026-06-19T11:03:02+08:00",
      "isAction": true,
      "status": "sent"
    },
    "assistantMessage2": {
      "id": "m103",
      "sessionId": 15,
      "role": "assistant",
      "content": "「看出来了。今天不太好。」",
      "timestamp": "2026-06-19T11:03:04+08:00",
      "isAction": false,
      "status": "sent"
    },
    "quotaRemaining": 18
  }
}
```

**业务逻辑**：
1. **免费用户消息配额检查**：30 条/天，超出返回 `42901`
2. **安全检测**：输入内容过安全审核（自伤、违法等）
3. **构建 Prompt**：
   - 角色卡（system prompt）→ 从 `characters` 表获取
   - 场景上下文 → `{{scene_context}}`
   - 记忆注入 → `{{memory}}`（三层记忆拼接）
   - 关系状态 → `{{relationship_status}}`
   - 最近 N 轮对话 → 上下文窗口
4. **模型选择**：
   - 免费用户 → 低成本模型（DeepSeek/Qwen）
   - 付费用户 → 高质量模型（Claude/GPT-4o）
5. **回复生成**：
   - AI 回复可能包含动作描述（`isAction=true`）和对话内容
   - 回复长度限制 100-200 字
6. **记忆更新**：后台异步更新第 1 层记忆（上下文窗口）
7. **消息计数**：仅用户发送的消息计入配额

**错误码**：
- `42901` — 今日消息数量已达上限
- `40001` — 内容安全审核不通过
- `50001` — AI 模型调用失败

---

### 8.2 获取消息历史

```
GET /chat/sessions/:sessionId/messages
```

**触发场景**：进入聊天页加载历史消息，或上滑加载更多

**入参**：

| 参数 | 位置 | 类型 | 必填 | 说明 |
|------|------|------|------|------|
| `sessionId` | path | int | 是 | 会话 ID |
| `before` | query | string | 否 | 加载此消息 ID 之前的消息（用于向上翻页） |
| `limit` | query | int | 否 | 每页条数，默认 30，最大 50 |

**出参**：

```json
{
  "code": 0,
  "data": {
    "items": [
      {
        "id": "m1",
        "sessionId": 15,
        "role": "assistant",
        "content": "他从手冲壶上抬起头，看了你一眼。\n没笑，但把手里的杯子放下，换了一只你上次用过的那种。\n\n「老样子？」",
        "timestamp": "2026-06-19T10:18:00+08:00",
        "isAction": false,
        "status": "sent"
      },
      {
        "id": "m2",
        "sessionId": 15,
        "role": "user",
        "content": "嗯，还是拿铁。今天多加一shot",
        "timestamp": "2026-06-19T10:20:00+08:00",
        "status": "sent"
      }
    ],
    "hasMore": true
  }
}
```

**业务逻辑**：
1. 默认返回最新的消息，`before` 用于加载更早的消息
2. 消息按时间正序排列
3. 进入聊天页时，标记所有未读消息为已读

---

### 8.3 重新生成回复

```
POST /chat/sessions/:sessionId/messages/:messageId/regenerate
```

**触发场景**：用户长按 AI 回复选择「不喜欢这个回复」

**入参**：

| 参数 | 位置 | 类型 | 必填 | 说明 |
|------|------|------|------|------|
| `sessionId` | path | int | 是 | 会话 ID |
| `messageId` | path | string | 是 | 要重新生成的 AI 消息 ID |

**出参**：

```json
{
  "code": 0,
  "data": {
    "originalMessageId": "m103",
    "newMessage": {
      "id": "m103-v2",
      "sessionId": 15,
      "role": "assistant",
      "content": "他低头看了一眼杯底，又加了点奶。\n「心情不好就多喝点甜的。不丢人。」",
      "timestamp": "2026-06-19T11:05:00+08:00",
      "isAction": false,
      "isRegenerated": true,
      "status": "sent"
    }
  }
}
```

**业务逻辑**：
1. `messageId` 必须是 `role=assistant` 的消息
2. 重新调用 LLM 生成回复
3. 原消息标记为已替换（软删除），保留历史
4. 重新生成不消耗消息配额

---

### 8.4 举报消息

```
POST /chat/sessions/:sessionId/messages/:messageId/report
```

**触发场景**：用户长按消息选择「举报」

**入参**：

```json
{
  "reason": "inappropriate",        // inappropriate/harmful/spam/other
  "detail": "内容涉及..."
}
```

**出参**：

```json
{
  "code": 0,
  "data": {
    "reportId": "r101"
  }
}
```

**业务逻辑**：
1. 记录举报信息到审核队列
2. 不删除消息，等待人工审核

---

## 九、关系模块

### 9.1 建立关系

```
POST /relations
```

**触发场景**：聊天 ≥ 5 轮后出现「建立关系」浮层，用户点击确认

**入参**：

```json
{
  "characterId": 1,
  "customNickname": "焦糖"         // 可选，专属称呼（角色对用户的昵称）
}
```

**出参**：

```json
{
  "code": 0,
  "data": {
    "id": 1,
    "characterId": 1,
    "characterName": "纪深",
    "status": "established",
    "customNickname": "焦糖",
    "establishedAt": "2026-06-19T11:03:07+08:00",
    "specialMessage": "他放下手里的杯子，认真看了你一眼。\n「好。」\n他拿起一只新的杯子，在杯底写了一个字。\n是你的名字。"
  }
}
```

**业务逻辑**：
1. **免费用户**：
   - 首次建立关系免费（¥0）
   - 已有 1 个关系时，需先订阅（返回 `40302`）
2. **付费用户**：
   - 不限建立关系数量
3. **关系建立后**：
   - 更新 `user_character_relations` 状态为 `established`
   - 生成角色专属的特殊回应（`specialMessage`）
   - 解锁第 2/3 层记忆
   - 解锁「他对你的了解」页面
   - 角色后续回复使用专属称呼
4. **支付**：如果免费用户第一次建立关系，需要 ¥6 一次性付费
   - 前端先调用 `POST /subscriptions/orders` 创建订单
   - 支付成功后回调，再调用本接口

**错误码**：
- `40301` — 聊天轮数不足 5 轮
- `40302` — 免费用户已达到关系上限
- `40303` — 已与该角色建立关系

---

### 9.2 获取我的关系列表

```
GET /relations
```

**触发场景**：进入「我的关系」页面

**入参**：无

**出参**：

```json
{
  "code": 0,
  "data": {
    "relations": [
      {
        "id": 1,
        "characterId": 1,
        "characterName": "纪深",
        "characterType": "BARISTA",
        "characterAvatarColor": "0xFF6B4E3D",
        "characterOccupation": "月下咖啡馆 咖啡师",
        "status": "established",
        "customNickname": "焦糖",
        "intimacyLevel": 15,
        "lastMessage": "「今天有支新豆子想给你试」",
        "lastMessageAt": "2026-06-19T11:01:00+08:00",
        "establishedAt": "2026-06-10T14:00:00+08:00"
      }
    ],
    "maxFreeRelations": 1,
    "canEstablishMore": false
  }
}
```

**业务逻辑**：
1. 只返回 `status=established` 或 `status=developing` 的关系
2. 按最近消息时间倒序
3. `canEstablishMore` 根据订阅状态判断

---

### 9.3 获取关系详情

```
GET /relations/:characterId
```

**触发场景**：点击关系卡片进入角色档案页

**入参**：

| 参数 | 位置 | 类型 | 必填 | 说明 |
|------|------|------|------|------|
| `characterId` | path | int | 是 | 角色 ID |

**出参**：

```json
{
  "code": 0,
  "data": {
    "id": 1,
    "characterId": 1,
    "characterName": "纪深",
    "characterType": "BARISTA",
    "status": "established",
    "customNickname": "焦糖",
    "intimacyLevel": 15,
    "establishedAt": "2026-06-10T14:00:00+08:00",
    "sessionCount": 12,
    "totalMessages": 156,
    "memories": [
      {
        "id": "1",
        "content": "叫你「焦糖」",
        "category": "称呼",
        "createdAt": "2026-06-10T14:00:00+08:00"
      }
    ]
  }
}
```

---

### 9.4 删除关系

```
DELETE /relations/:characterId
```

**触发场景**：用户在关系详情页选择「解除关系」

**入参**：

| 参数 | 位置 | 类型 | 必填 | 说明 |
|------|------|------|------|------|
| `characterId` | path | int | 是 | 角色 ID |

**出参**：

```json
{
  "code": 0,
  "data": null
}
```

**业务逻辑**：
1. 软删除关系记录
2. 第 2/3 层记忆标记为「无关系关联」但仍保留 30 天
3. 不退还建立关系的费用
4. 解除后，该角色对用户回到 `chatting` 状态

---

## 十、记忆模块

### 10.1 获取角色对用户的记忆

```
GET /memories/:characterId
```

**触发场景**：在角色档案页查看「他对你的了解」

**入参**：

| 参数 | 位置 | 类型 | 必填 | 说明 |
|------|------|------|------|------|
| `characterId` | path | int | 是 | 角色 ID |

**出参**：

```json
{
  "code": 0,
  "data": {
    "characterId": 1,
    "characterName": "纪深",
    "customNickname": "焦糖",
    "memories": [
      {
        "id": "1",
        "content": "叫你「焦糖」",
        "category": "称呼",
        "importance": 5,
        "createdAt": "2026-06-10T14:00:00+08:00",
        "updatedAt": "2026-06-10T14:00:00+08:00"
      },
      {
        "id": "2",
        "content": "你通常下午3点来",
        "category": "习惯",
        "importance": 3,
        "createdAt": "2026-06-12T15:00:00+08:00",
        "updatedAt": "2026-06-12T15:00:00+08:00"
      },
      {
        "id": "5",
        "content": "上次你和同事吵了架才来喝咖啡",
        "category": "事件",
        "importance": 4,
        "createdAt": "2026-06-15T17:30:00+08:00",
        "updatedAt": "2026-06-15T17:30:00+08:00"
      }
    ]
  }
}
```

**业务逻辑**：
1. 仅已建立关系的用户可访问
2. 返回第 3 层记忆（关系档案），按重要性排序
3. 记忆分类：称呼 / 习惯 / 事件 / 人物

**错误码**：
- `40304` — 未建立关系，无权访问记忆

---

### 10.2 更新记忆条目

```
PUT /memories/:characterId/:memoryId
```

**触发场景**：用户在记忆编辑弹窗中修改记忆内容

**入参**：

```json
{
  "content": "你通常下午3点来，喜欢坐吧台",
  "category": "习惯"
}
```

**出参**：

```json
{
  "code": 0,
  "data": {
    "id": "2",
    "content": "你通常下午3点来，喜欢坐吧台",
    "category": "习惯",
    "importance": 3,
    "updatedAt": "2026-06-19T11:03:07+08:00"
  }
}
```

**业务逻辑**：
1. 用户修改的记忆会标记为「用户编辑」，优先级高于 AI 自动提取的记忆
2. 敏感词检测
3. 修改后，下次对话时注入更新后的记忆

---

### 10.3 删除记忆条目

```
DELETE /memories/:characterId/:memoryId
```

**触发场景**：用户在记忆编辑弹窗中删除某条记忆

**入参**：

| 参数 | 位置 | 类型 | 必填 | 说明 |
|------|------|------|------|------|
| `characterId` | path | int | 是 | 角色 ID |
| `memoryId` | path | string | 是 | 记忆条目 ID |

**出参**：

```json
{
  "code": 0,
  "data": null
}
```

**业务逻辑**：
1. 软删除记忆条目
2. 删除后，AI 后续对话不再注入该条记忆

---

## 十一、订阅与支付模块

### 11.1 获取订阅状态

```
GET /subscriptions/status
```

**触发场景**：进入「我的」页面、订阅会员页

**入参**：无

**出参**：

```json
{
  "code": 0,
  "data": {
    "tier": "monthly",
    "planName": "月卡",
    "startedAt": "2026-06-19T00:00:00+08:00",
    "expiresAt": "2026-07-19T00:00:00+08:00",
    "autoRenew": true,
    "daysRemaining": 30,
    "features": {
      "unlimitedMessages": true,
      "highQualityModel": true,
      "unlimitedRelations": true,
      "deepMemory": true,
      "priorityResponse": true
    }
  }
}
```

**免费用户返回**：

```json
{
  "code": 0,
  "data": {
    "tier": "free",
    "planName": "体验版",
    "startedAt": null,
    "expiresAt": null,
    "autoRenew": false,
    "daysRemaining": 0,
    "features": {
      "unlimitedMessages": false,
      "highQualityModel": false,
      "unlimitedRelations": false,
      "deepMemory": false,
      "priorityResponse": false
    },
    "quota": {
      "dailyMessageLimit": 30,
      "dailyMessageUsed": 12,
      "maxFreeRelations": 1
    }
  }
}
```

---

### 11.2 创建订阅订单

```
POST /subscriptions/orders
```

**触发场景**：用户在订阅页点击「立即订阅」或建立关系需付费时

**入参**：

```json
{
  "planType": "monthly",             // monthly/quarterly/relation
  "paymentMethod": "wechat",         // wechat/alipay
  "characterId": null                // 仅 planType=relation 时必填
}
```

**出参**：

```json
{
  "code": 0,
  "data": {
    "orderId": "ORD20260619110307001",
    "planType": "monthly",
    "amount": 2900,                    // 金额，单位：分
    "amountDisplay": "¥29.00",
    "paymentMethod": "wechat",
    "paymentParams": {                 // 微信/支付宝支付参数，前端调起支付
      "appId": "wx...",
      "timeStamp": "1718766187",
      "nonceStr": "...",
      "package": "prepay_id=...",
      "signType": "RSA",
      "paySign": "..."
    },
    "expiresAt": "2026-06-19T11:18:07+08:00"    // 订单过期时间（15 分钟）
  }
}
```

**业务逻辑**：
1. 根据套餐类型计算金额：
   - `monthly`：¥29
   - `quarterly`：¥69
   - `relation`：¥6（建立关系一次性费用）
2. 调用微信/支付宝预下单接口获取支付参数
3. 订单 15 分钟内未支付自动取消

**错误码**：
- `40401` — 已有有效订阅，不可重复购买
- `40402` — 订单创建失败

---

### 11.3 支付回调

```
POST /subscriptions/callback
```

**触发场景**：微信/支付宝支付成功后回调（服务端接口，前端不直接调用）

**入参**：微信/支付宝回调格式（签名验证后解析）

**出参**：

```json
{
  "code": 0,
  "message": "success"
}
```

**业务逻辑**：
1. 验证回调签名
2. 更新订单状态为已支付
3. 根据订单类型：
   - `monthly`/`quarterly`：更新 `subscriptions` 表，设置到期时间
   - `relation`：标记关系费用已支付，等待前端调用 `POST /relations`
4. 发送支付成功通知

---

### 11.4 取消订阅（自动续费）

```
DELETE /subscriptions
```

**触发场景**：用户在设置页取消自动续费

**入参**：无

**出参**：

```json
{
  "code": 0,
  "data": {
    "tier": "monthly",
    "expiresAt": "2026-07-19T00:00:00+08:00",
    "autoRenew": false,
    "message": "订阅将在到期日后停止，期间仍可享受会员权益。"
  }
}
```

**业务逻辑**：
1. 仅取消自动续费，当前周期内权益不变
2. 到期后降级为免费用户

---

## 十二、设置模块

### 12.1 获取用户设置

```
GET /settings
```

**触发场景**：进入设置页

**入参**：无

**出参**：

```json
{
  "code": 0,
  "data": {
    "notifications": {
      "pushEnabled": true,
      "newMessage": true,
      "characterProactive": true,
      "relationshipUpdate": true,
      "subscriptionAlerts": true,
      "marketing": false,
      "soundEnabled": true,
      "vibrationEnabled": true,
      "quietHoursEnabled": false,
      "quietHoursStart": "22:00",
      "quietHoursEnd": "08:00"
    },
    "privacy": {
      "dataCollection": true,
      "personalizedRecommendation": true
    },
    "account": {
      "hasPhone": true,
      "phone": "138****8000",
      "hasPassword": false,
      "wechatBound": true
    }
  }
}
```

---

### 12.2 更新通知设置

```
PUT /settings/notifications
```

**触发场景**：用户在通知设置页修改开关

**入参**：

```json
{
  "pushEnabled": true,
  "newMessage": true,
  "characterProactive": true,
  "relationshipUpdate": true,
  "subscriptionAlerts": true,
  "marketing": false,
  "soundEnabled": true,
  "vibrationEnabled": true,
  "quietHoursEnabled": true,
  "quietHoursStart": "22:00",
  "quietHoursEnd": "08:00"
}
```

**出参**：

```json
{
  "code": 0,
  "data": {
    "pushEnabled": true,
    "newMessage": true,
    "characterProactive": true,
    "relationshipUpdate": true,
    "subscriptionAlerts": true,
    "marketing": false,
    "soundEnabled": true,
    "vibrationEnabled": true,
    "quietHoursEnabled": true,
    "quietHoursStart": "22:00",
    "quietHoursEnd": "08:00"
  }
}
```

**业务逻辑**：
1. 只更新传入的字段
2. `pushEnabled` 为通知总开关，关闭后不发送任何推送
3. `characterProactive` 控制角色主动联系功能
3. `subscriptionAlerts` 控制订阅到期/续费提醒
4. `soundEnabled` / `vibrationEnabled` 控制提醒方式
5. `quietHours` 控制免打扰时段

---

### 12.3 更新隐私设置

```
PUT /settings/privacy
```

**触发场景**：用户在隐私设置页修改开关

**入参**：

```json
{
  "dataCollection": true,
  "personalizedRecommendation": true
}
```

**出参**：

```json
{
  "code": 0,
  "data": {
    "dataCollection": true,
    "personalizedRecommendation": true
  }
}
```

**业务逻辑**：
1. `dataCollection=false`：不收集用户行为数据用于优化
2. `personalizedRecommendation=false`：不使用用户数据做个性化推荐
3. 关闭数据收集后，记忆系统仍正常运行（属于核心功能，不属于"数据收集"）

---

## 十三、反馈模块

### 13.1 提交反馈

```
POST /feedback
```

**触发场景**：用户在帮助与反馈页提交反馈

**入参**：

```json
{
  "category": "feature_suggestion",    // feature_suggestion/bug_report/content_report/other
  "content": "希望能增加语音功能",
  "contact": "13800138000"             // 可选，手机号或邮箱
}
```

**出参**：

```json
{
  "code": 0,
  "data": {
    "feedbackId": "fb101"
  }
}
```

**业务逻辑**：
1. 记录反馈内容
2. 敏感词检测
3. `content_report` 类型的反馈优先处理

---

## 十四、推送通知模块

### 14.1 注册推送 Token

```
POST /push/tokens
```

**触发场景**：App 启动时、Token 更新时

**入参**：

```json
{
  "token": "apns_token_string...",
  "platform": "ios",                  // ios/android
  "deviceId": "device_uuid"
}
```

**出参**：

```json
{
  "code": 0,
  "data": null
}
```

**业务逻辑**：
1. 记录或更新推送 Token
2. 同一设备只保留最新 Token
3. 用户登出时解除关联

---

## 附录 A：错误码定义

### HTTP 状态码

| 状态码 | 含义 |
|--------|------|
| 200 | 成功 |
| 400 | 请求参数错误 |
| 401 | 未授权 |
| 403 | 权限不足 |
| 404 | 资源不存在 |
| 429 | 请求过于频繁 |
| 500 | 服务器内部错误 |

### 业务错误码

| 错误码 | HTTP 状态码 | 说明 |
|--------|------------|------|
| 0 | 200 | 成功 |
| 40001 | 400 | 内容安全审核不通过 |
| 40002 | 400 | 请求参数校验失败 |
| 40101 | 401 | Token 无效或已过期 |
| 40102 | 400 | 验证码错误或已过期 |
| 40103 | 400 | 手机号已绑定其他账号 |
| 40301 | 403 | 聊天轮数不足，无法建立关系 |
| 40302 | 403 | 免费用户已达到关系上限 |
| 40303 | 403 | 已与该角色建立关系 |
| 40304 | 403 | 未建立关系，无权访问记忆 |
| 40305 | 403 | 无权访问 |
| 40401 | 409 | 已有有效订阅 |
| 40402 | 500 | 订单创建失败 |
| 42901 | 429 | 今日消息数量已达上限 |
| 42902 | 429 | 验证码发送过于频繁 |
| 50001 | 500 | AI 模型调用失败 |
| 50002 | 500 | 第三方服务异常 |

---

## 附录 B：枚举值汇总

### RelationStatus（关系状态）

| 值 | 说明 |
|----|------|
| `browsing` | 遇见（在场景中看到角色） |
| `chatting` | 聊天中（可以聊，没有关系） |
| `established` | 已建立关系 |
| `developing` | 关系发展中（Phase 2） |

### SubscriptionTier（订阅层级）

| 值 | 说明 |
|----|------|
| `free` | 体验版 |
| `monthly` | 月卡 ¥29/月 |
| `quarterly` | 季卡 ¥69/季 |

### CharacterType（角色类型）

| 值 | 说明 |
|----|------|
| `BARISTA` | 咖啡师（纪深） |
| `MUSICIAN` | 驻唱（鹿鸣） |
| `REGULAR` | 常客（顾时安） |
| `WRITER` | 作家（沈知舟） |

### MessageRole（消息角色）

| 值 | 说明 |
|----|------|
| `user` | 用户消息 |
| `assistant` | AI 角色消息 |

### MessageStatus（消息状态）

| 值 | 说明 |
|----|------|
| `sending` | 发送中 |
| `sent` | 已发送 |
| `read` | 已读 |

### MemoryCategory（记忆分类）

| 值 | 说明 |
|----|------|
| `称呼` | 角色对用户的昵称/称呼 |
| `习惯` | 用户的生活习惯 |
| `事件` | 重要的事件经历 |
| `人物` | 用户提到的重要人物 |

### FeedbackCategory（反馈分类）

| 值 | 说明 |
|----|------|
| `feature_suggestion` | 功能建议 |
| `bug_report` | Bug 反馈 |
| `content_report` | 内容举报 |
| `other` | 其他 |

### PlanType（套餐类型）

| 值 | 说明 | 价格 |
|----|------|------|
| `monthly` | 月卡 | ¥29/月 |
| `quarterly` | 季卡 | ¥69/季 |
| `relation` | 建立关系（一次性） | ¥6 |
