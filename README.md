<div align="center">

# 月下 · Under Moonlight

**月下有酒，陪你天涯一味**

一款基于大语言模型的 AI 角色情感陪伴应用，用户可与多位性格各异的虚拟角色进行沉浸式对话。

[![License](https://img.shields.io/badge/license-MIT-blue.svg)](./LICENSE)
[![Backend](https://img.shields.io/badge/backend-Spring%20Boot%203-6DB33F.svg)](#后端-backend)
[![Frontend](https://img.shields.io/badge/frontend-Flutter-02569B.svg)](#前端-frontend)
[![Java](https://img.shields.io/badge/Java-17-orange.svg)](#)
[![Dart](https://img.shields.io/badge/Dart-3.2+-0175C2.svg)](#)

</div>

---

## 项目简介

**月下** 是一个完整的 AI 角色陪伴聊天应用，包含 **Flutter 跨平台前端** 与 **Spring Boot 后端**，对接 OpenAI / Anthropic 兼容协议的大语言模型，实现角色对话、关系养成、记忆系统、订阅付费等完整业务闭环。

本仓库为 MVP（最小可行产品）版本，作为学习与参考用途开源，适合用于了解：

- 如何用 LLM 构建有「人设」「记忆」「关系」的角色陪伴产品
- Spring Boot + MyBatis-Plus 的分层后端工程实践
- Flutter Repository-Provider 分层架构实践
- 多协议 LLM 适配（OpenAI / Anthropic）的抽象设计

> ⚠️ **声明**：本项目为技术演示与学习参考，不含任何真实用户数据。所有示例配置中的密钥、地址均为占位符，请在自有环境中替换为真实值。

---

## 功能特性

| 模块 | 功能 |
|------|------|
| 🔐 认证 | 微信登录、手机号验证码登录、JWT Token 刷新 |
| 💬 对话 | 多角色沉浸式聊天、场景化系统提示词、上下文窗口管理、自动摘要 |
| 🎭 角色 | 多角色人设、角色状态文案、角色档案 |
| ❤️ 关系 | 聊天达到条件可建立关系、关系等级、关系列表 |
| 🧠 记忆 | 角色对用户的长期记忆、记忆条目增改删 |
| 💎 订阅 | 免费额度限制、付费套餐、订单与支付回调 |
| ⚙️ 设置 | 通知设置、隐私设置、个人资料 |
| 🛡️ 安全 | 敏感词过滤、内容审核、消息举报 |
| 🔔 推送 | 推送 Token 注册 |

---

## 技术栈

### 后端 (Backend)

| 类别 | 技术 | 版本 |
|------|------|------|
| 框架 | Spring Boot | 3.2.5 |
| 语言 | Java | 17 |
| ORM | MyBatis-Plus | 3.5.6 |
| 数据库 | MySQL | 8.0 |
| 缓存 | Redis | — |
| 安全 | Spring Security + JWT (jjwt) | 0.12.5 |
| 实时通信 | Spring WebSocket | — |
| 构建工具 | Gradle (Kotlin DSL) | — |

### 前端 (Frontend)

| 类别 | 技术 | 版本 |
|------|------|------|
| 框架 | Flutter | SDK ≥3.2.0 |
| 语言 | Dart | ≥3.2.0 |
| 状态管理 | Provider + ChangeNotifier | ^6.1.1 |
| 路由 | GoRouter | ^13.0.0 |
| 动画 | flutter_animate | ^4.5.0 |
| 内购 | in_app_purchase | ^3.1.13 |

---

## 目录结构

```
05-development/
├── backend/                  # Spring Boot 后端
│   ├── src/main/java/com/yuexia/
│   │   ├── controller/       # REST 接口层（13 个 Controller）
│   │   ├── service/          # 业务逻辑层（含 impl 实现 + LLM 协议适配）
│   │   ├── mapper/           # MyBatis-Plus Mapper
│   │   ├── entity/           # 数据库实体
│   │   ├── dto/              # 数据传输对象
│   │   ├── config/           # 配置类（Security / WebSocket / MyBatis 等）
│   │   ├── security/         # JWT 认证
│   │   ├── exception/        # 全局异常与错误码
│   │   └── scheduler/        # 定时任务（每日额度重置等）
│   ├── src/main/resources/
│   │   ├── application.yml            # 主配置
│   │   ├── application-dev.yml.example # 开发配置模板（复制后填入真实值）
│   │   └── db/
│   │       ├── init.sql      # 建表脚本
│   │       └── seed.sql      # 种子数据（角色、场景等）
│   ├── docs/
│   │   ├── api-design.md     # 完整接口设计文档（34 个接口）
│   │   ├── docker-deploy.md  # Docker 部署指南
│   │   └── development-tasks.md
│   ├── Dockerfile           # 后端镜像（多阶段构建 + 非 root）
│   ├── docker-compose.yml   # MySQL + Redis + 后端 编排
│   ├── .env.docker.example  # Docker 环境变量模板
│   └── build.gradle.kts
│
└── frontend/                 # Flutter 前端
    ├── lib/
    │   ├── pages/            # 页面层
    │   ├── widgets/          # 可复用组件
    │   ├── providers/        # 状态管理
    │   ├── data/repositories/# 数据仓库层
    │   ├── services/         # API 客户端 / 错误处理
    │   ├── models/           # 数据模型
    │   └── theme/            # 设计系统（颜色/间距/字体 token）
    └── pubspec.yaml
```

---

## 快速开始

### 方式一：Docker 一键启动后端（推荐）

无需本地安装 MySQL / Redis / JDK，仅需 Docker。完整说明见 [后端 Docker 部署指南](./backend/docs/docker-deploy.md)：

```bash
cd backend

# 1) 准备环境变量（至少填入 LLM_API_KEY / JWT_SECRET / DB_PASSWORD）
cp .env.docker.example .env.docker

# 2) 准备生产 profile 配置（纯占位，敏感值由环境变量注入）
cp src/main/resources/application-prod.yml.example src/main/resources/application-prod.yml

# 3) 一键构建并启动 MySQL + Redis + 后端（首次自动建表并导入种子数据）
docker compose --env-file .env.docker up -d --build
```

后端将运行在 `http://127.0.0.1:8080`，接口前缀 `/api`。前端为 Flutter App，需单独运行（见下方「启动前端」）。

### 方式二：本地手动启动

#### 前置依赖

- JDK 17+
- MySQL 8.0+
- Redis
- Flutter SDK 3.2+
- 一个 OpenAI / Anthropic 兼容协议的 LLM API Key

#### 1. 启动后端

```bash
cd backend

# 1) 初始化数据库
mysql -u root -p < src/main/resources/db/init.sql
mysql -u root -p yuexia < src/main/resources/db/seed.sql

# 2) 准备开发配置（复制模板后填入真实凭据）
cp src/main/resources/application-dev.yml.example src/main/resources/application-dev.yml

# 3) 通过环境变量注入敏感信息（推荐），或直接编辑 application-dev.yml
export DB_PASSWORD=your-mysql-password
export REDIS_PASSWORD=your-redis-password
export LLM_API_KEY=your-llm-api-key

# 4) 运行
./gradlew bootRun
```

后端默认监听 `http://127.0.0.1:8080`，接口基础路径 `/api`。

#### 2. 启动前端

```bash
cd frontend

flutter pub get
flutter run
```

> 前端默认连接 `http://127.0.0.1:8080/api`（见 `lib/services/api_client.dart`），可在应用内或常量中调整。Android 模拟器请使用 `10.0.2.2` 代替 `127.0.0.1`。

详细说明分别见 [`backend/README.md`](./backend/README.md) 与 [`frontend/README.md`](./frontend/README.md)。

> 🛠️ 想在月下之上做定制开发？请阅读 [**二次开发指南** `SECONDARY_DEVELOPMENT.md`](./SECONDARY_DEVELOPMENT.md)，内含后端新增模块、接入新 LLM 协议、前端新增页面的完整实战步骤。

---

## 配置说明

所有敏感配置均通过环境变量注入，**不要将真实凭据写入提交到仓库的文件**：

| 环境变量 | 说明 | 默认值 |
|----------|------|--------|
| `DB_HOST` / `DB_PORT` / `DB_NAME` | MySQL 连接 | `127.0.0.1` / `3306` / `yuexia` |
| `DB_USERNAME` / `DB_PASSWORD` | MySQL 账号密码 | `root` / 空 |
| `REDIS_HOST` / `REDIS_PORT` / `REDIS_PASSWORD` | Redis 连接 | `127.0.0.1` / `6379` / 空 |
| `LLM_BASE_URL` | LLM 服务地址 | `https://api.openai.com/v1` |
| `LLM_API_KEY` | LLM API 密钥 | 空（必填） |
| `LLM_MODEL_FREE` / `LLM_MODEL_PAID` | 免费/付费模型名 | `gpt-4o-mini` / `gpt-4o` |
| `JWT_SECRET` | JWT 签名密钥 | 开发默认值（生产必须替换） |

---

## 文档导航

| 文档 | 说明 |
|------|------|
| [架构文档](./docs/architecture.md) | 系统架构、分层、认证/对话/关系流程图 |
| [未来规划 Roadmap](./ROADMAP.md) | 记忆系统、角色打磨、场景扩展的演进方向 |
| [二次开发指南](./SECONDARY_DEVELOPMENT.md) | 如何在月下之上构建你自己的产品 |
| [接口设计](./backend/docs/api-design.md) | 完整 34 个 REST 接口（请求/响应/错误码/枚举） |
| [Docker 部署](./backend/docs/docker-deploy.md) | 一键容器化部署后端 |
| [后端 README](./backend/README.md) | 后端工程结构与启动 |
| [前端 README](./frontend/README.md) | 前端架构与设计系统 |
| [贡献指南](./CONTRIBUTING.md) | 如何参与贡献 |
| [安全政策](./SECURITY.md) | 漏洞报告与安全最佳实践 |
| [行为准则](./CODE_OF_CONDUCT.md) | 社区行为规范 |
| [更新日志](./CHANGELOG.md) | 版本变更记录 |

---

## 贡献指南

欢迎提交 Issue 与 Pull Request，详见 [CONTRIBUTING.md](./CONTRIBUTING.md)。

## 开源协议

本项目基于 [MIT License](./LICENSE) 开源。

---

<div align="center">
<sub>月下有酒，陪你天涯一味 🌙</sub>
</div>
