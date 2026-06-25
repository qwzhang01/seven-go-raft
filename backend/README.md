# 月下 · 后端服务（Under Moonlight Backend）

> AI 角色情感陪伴应用的后端，基于 Spring Boot 3 + MyBatis-Plus，对接 OpenAI / Anthropic 兼容协议的大语言模型。

## 技术栈

| 类别 | 技术 | 版本 |
|------|------|------|
| 框架 | Spring Boot | 3.2.5 |
| 语言 | Java | 17 |
| ORM | MyBatis-Plus | 3.5.6 |
| 数据库 | MySQL | 8.0 |
| 缓存 | Redis | — |
| 安全 | Spring Security + JWT (jjwt 0.12.5) | — |
| 实时通信 | Spring WebSocket | — |
| 构建 | Gradle (Kotlin DSL) | — |

## 项目结构

```
src/main/java/com/yuexia/
├── YuexiaApplication.java     # 应用入口
├── controller/                # REST 接口层
│   ├── AuthController         # 认证（登录/刷新/登出）
│   ├── UserController         # 用户资料
│   ├── SceneController        # 场景
│   ├── CharacterController    # 角色
│   ├── ChatSessionController  # 会话
│   ├── ChatMessageController  # 消息（发送/历史/重生成/举报）
│   ├── RelationController     # 关系
│   ├── MemoryController       # 记忆
│   ├── SubscriptionController # 订阅与支付
│   ├── SettingsController     # 设置
│   ├── FeedbackController     # 反馈
│   └── PushController         # 推送 Token
├── service/                   # 业务逻辑层
│   ├── impl/                  # 业务实现
│   └── llm/                   # LLM 协议适配
│       ├── LlmProtocolAdapter        # 适配器接口
│       ├── LlmProtocolAdapterFactory # 工厂（按配置选择协议）
│       ├── OpenAiProtocolAdapter     # OpenAI 协议实现
│       └── AnthropicProtocolAdapter  # Anthropic 协议实现
├── mapper/                    # MyBatis-Plus Mapper
├── entity/                    # 数据库实体
├── dto/                       # 数据传输对象（请求/响应 VO）
├── config/                    # 配置类
│   ├── SecurityConfig         # 安全 / 跨域 / 鉴权放行
│   ├── WebSocketConfig        # WebSocket
│   ├── MybatisPlusConfig      # 分页插件 / 元数据填充
│   ├── ObjectMapperConfig     # Jackson 序列化
│   ├── RestTemplateConfig     # HTTP 客户端
│   ├── LlmProperties          # LLM 配置绑定
│   └── GlobalExceptionHandler # 全局异常处理
├── security/                  # JWT 工具与过滤器
├── exception/                 # 业务异常与错误码
└── scheduler/                 # 定时任务（每日免费额度重置等）
```

## 核心设计

### 分层架构

```
Controller  → 接收请求、参数校验、调用 Service
Service     → 业务逻辑编排（接口 + impl 实现分离）
Mapper      → MyBatis-Plus 数据访问
Entity/DTO  → 数据库实体 / 接口数据传输对象
```

### 统一响应与异常

- 所有接口经 `ApiResponseResponseBodyAdvice` 包装为统一 `ApiResponse<T>` 结构
- 业务错误通过 `BusinessException` + `ErrorCode` 抛出，由 `GlobalExceptionHandler` 统一处理

### LLM 多协议适配

通过 `LlmProtocolAdapterFactory` 根据 `app.llm.protocol` 配置（`openai` / `anthropic`）选择对应适配器，业务层无需关心底层协议差异。免费用户与付费用户使用不同模型（`model-free` / `model-paid`）。

### 对话上下文管理

- 上下文窗口轮数可配（`context-window-rounds`）
- 超过阈值自动摘要（`summary-threshold-rounds` + `auto-summary`）
- 免费用户每日消息额度限制（`free-daily-limit`），由定时任务每日重置

## 快速开始

### 前置依赖

- JDK 17+
- MySQL 8.0+
- Redis
- LLM API Key（OpenAI / Anthropic 兼容）

### 步骤

```bash
# 1) 初始化数据库
mysql -u root -p -e "CREATE DATABASE IF NOT EXISTS yuexia DEFAULT CHARSET utf8mb4;"
mysql -u root -p yuexia < src/main/resources/db/init.sql
mysql -u root -p yuexia < src/main/resources/db/seed.sql

# 2) 准备开发配置
cp src/main/resources/application-dev.yml.example src/main/resources/application-dev.yml

# 3) 注入敏感配置（推荐用环境变量）
export DB_PASSWORD=your-mysql-password
export REDIS_PASSWORD=your-redis-password
export LLM_API_KEY=your-llm-api-key
export JWT_SECRET=your-strong-jwt-secret

# 4) 运行
./gradlew bootRun
```

服务启动后监听 `http://127.0.0.1:8080`，接口基础路径为 `/api`（即完整路径形如 `http://127.0.0.1:8080/api/v1/...`）。

### 构建可执行 Jar

```bash
./gradlew build
java -jar build/libs/yuexia-backend-0.1.0.jar
```

### Docker 部署（推荐）

一键拉起 MySQL / Redis / 后端三件套：

```bash
cp src/main/resources/application-prod.yml.example src/main/resources/application-prod.yml
cp .env.docker.example .env.docker        # 编辑填入 DB_PASSWORD / JWT_SECRET / LLM_API_KEY
docker compose --env-file .env.docker up -d --build
```

完整说明（环境变量、常用命令、生产建议、FAQ）见 [`docs/docker-deploy.md`](./docs/docker-deploy.md)。

## 配置项

主配置见 `application.yml`，环境相关敏感配置见 `application-dev.yml`（由 `.example` 模板复制而来，已被 `.gitignore` 忽略）。

| 配置项 | 说明 | 默认 |
|--------|------|------|
| `app.llm.protocol` | LLM 协议：`openai` / `anthropic` | `openai` |
| `app.llm.base-url` | LLM 服务地址 | OpenAI 官方 |
| `app.llm.api-key` | LLM 密钥（`${LLM_API_KEY}`） | 空 |
| `app.llm.model-free` / `model-paid` | 免费 / 付费模型 | `gpt-4o-mini` / `gpt-4o` |
| `app.security.jwt-secret` | JWT 签名密钥（生产必须替换） | 开发默认值 |
| `app.security.jwt-expiration-ms` | Token 有效期 | 86400000（1 天） |
| `app.chat.free-daily-limit` | 免费用户每日消息数 | 30 |
| `app.chat.max-response-tokens` | 单次回复最大 token | 300 |
| `app.chat.context-window-rounds` | 上下文窗口轮数 | 20 |
| `app.chat.summary-threshold-rounds` | 触发摘要的轮数 | 15 |

> ⚠️ **安全提示**：切勿将真实数据库密码、Redis 密码、LLM API Key、JWT 密钥提交到仓库。请统一通过环境变量或被 `.gitignore` 忽略的本地配置文件注入。

## 接口文档

完整 REST 接口设计（34 个接口，含请求/响应示例、错误码、枚举）见 [`docs/api-design.md`](./docs/api-design.md)。

## 数据库

- 建表脚本：`src/main/resources/db/init.sql`
- 种子数据：`src/main/resources/db/seed.sql`（包含示例角色、场景、状态文案等）
