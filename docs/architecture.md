# 月下 · 系统架构

本文档描述月下（Under Moonlight）的整体技术架构、模块划分与核心数据流。

## 1. 总体架构

```mermaid
graph TB
    subgraph Client[客户端]
        APP[Flutter App<br/>iOS / Android]
    end

    subgraph Server[后端服务 Spring Boot]
        CTRL[Controller 层<br/>REST API]
        SVC[Service 层<br/>业务逻辑]
        LLMAD[LLM 协议适配层]
        MAPPER[Mapper 层<br/>MyBatis-Plus]
    end

    subgraph Infra[基础设施]
        MYSQL[(MySQL)]
        REDIS[(Redis)]
        LLM[LLM 服务<br/>OpenAI / Anthropic 兼容]
    end

    APP -->|HTTP / JWT| CTRL
    CTRL --> SVC
    SVC --> MAPPER
    SVC --> LLMAD
    MAPPER --> MYSQL
    SVC --> REDIS
    LLMAD -->|HTTPS| LLM
```

## 2. 技术分层

### 后端（Spring Boot 3 + Java 17）

| 层 | 职责 |
|----|------|
| **Controller** | 接收 HTTP 请求、参数校验、统一响应封装 |
| **Service / impl** | 业务逻辑编排，接口与实现分离 |
| **LLM 适配层** | 通过工厂按配置选择 OpenAI / Anthropic 协议适配器 |
| **Mapper** | MyBatis-Plus 数据访问 |
| **Entity / DTO** | 数据库实体 / 接口数据传输对象 |
| **Config** | 安全、WebSocket、序列化、HTTP 客户端等配置 |
| **Security** | JWT 认证过滤器与工具 |
| **Scheduler** | 定时任务（如每日免费额度重置） |

### 前端（Flutter + Dart）

采用 **Repository-Provider** 分层与单向数据流：

```
Pages → Widgets → Providers → Repositories → Services(ApiClient) → 后端
```

详见 [`frontend/README.md`](../frontend/README.md)。

## 3. 认证流程

```mermaid
sequenceDiagram
    participant App
    participant Auth as AuthController
    participant JWT as JwtUtil

    App->>Auth: POST /auth/wechat 或 /auth/phone
    Auth->>JWT: 签发 JWT Token
    JWT-->>Auth: accessToken
    Auth-->>App: { token, user }
    Note over App: 后续请求携带 Authorization: Bearer <token>
    App->>Auth: POST /auth/refresh（Token 即将过期时）
    Auth-->>App: 新 Token
```

## 4. 对话核心流程

```mermaid
sequenceDiagram
    participant App
    participant Chat as ChatMessageService
    participant Prompt as SystemPromptService
    participant LLM as LLM 适配器

    App->>Chat: POST /chat/sessions/:id/messages
    Chat->>Chat: 校验每日额度（免费用户）
    Chat->>Prompt: 构建系统提示词<br/>(角色卡 + 记忆 + 关系状态)
    Prompt-->>Chat: System Prompt
    Chat->>LLM: 发送上下文（窗口轮数受限）
    LLM-->>Chat: AI 回复
    Chat->>Chat: 敏感词过滤 / 内容审核
    Chat->>Chat: 必要时触发上下文摘要
    Chat-->>App: { userMessage, assistantMessage }
```

### 关键设计点

- **上下文窗口**：仅保留最近 N 轮对话（`app.chat.context-window-rounds`）发送给 LLM，控制 token 成本。
- **自动摘要**：超过阈值（`summary-threshold-rounds`）时自动摘要历史，保留长期上下文。
- **额度控制**：免费用户每日消息上限（`free-daily-limit`），由 `DailyResetScheduler` 每日重置。
- **多协议适配**：`LlmProtocolAdapterFactory` 根据 `app.llm.protocol` 返回对应适配器，业务层与具体协议解耦。

## 5. 关系与记忆系统

```mermaid
graph LR
    CHAT[聊天对话] -->|达到条件| REL[建立关系]
    REL --> UNLOCK[解锁专属称呼/记忆]
    CHAT --> MEM[沉淀记忆条目]
    MEM --> PROMPT[注入后续对话的系统提示词]
    REL --> PROMPT
```

- **关系**：聊天达到一定轮数后可建立关系，关系状态影响角色的语气与称呼。
- **记忆**：角色对用户的长期记忆条目，可被用户查看 / 修改 / 删除，并在后续对话中注入提示词，实现"被记住"的体验。

## 6. 数据模型概览

主要实体（详见 `backend/src/main/resources/db/init.sql`）：

| 实体 | 说明 |
|------|------|
| `User` | 用户 |
| `Character` | 角色 |
| `Scene` | 场景 |
| `ChatSession` / `ChatMessage` | 会话与消息 |
| `UserCharacterRelation` | 用户与角色的关系 |
| `Memory` | 角色对用户的记忆 |
| `Subscription` / `Order` | 订阅与订单 |
| `UserSettings` | 用户设置 |
| `Feedback` / `MessageReport` | 反馈与举报 |
| `PushToken` | 推送 Token |

## 7. 安全与配置

- 所有敏感配置（数据库 / Redis / LLM / JWT）通过环境变量注入，详见根级 [README](../README.md#配置说明) 与 [.env.example](../.env.example)。
- JWT 鉴权由 `JwtAuthenticationFilter` 拦截，登录类接口在 `SecurityConfig` 中放行。
- 内容安全：敏感词过滤 + 内容审核 + 消息举报机制。
