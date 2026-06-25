# 月下 · 后端 Docker 部署指南

基于 `Dockerfile` + `docker-compose.yml`，一键拉起 **MySQL 8 / Redis 7 / Spring Boot 后端** 三个服务。

## 一、前置条件

- Docker 20.10+ 与 Docker Compose v2（`docker compose` 命令）
- 一个 LLM API Key（OpenAI / Anthropic 兼容）

## 二、文件说明

| 文件 | 作用 |
|------|------|
| `Dockerfile` | 多阶段构建：阶段一用 JDK 17 + Gradle 构建 Jar，阶段二用 JRE 运行，非 root 用户 |
| `docker-compose.yml` | 编排 MySQL / Redis / 后端，含健康检查、数据卷、内部网络 |
| `.dockerignore` | 缩小构建上下文，排除 `build/`、本地配置等 |
| `.env.docker.example` | 环境变量模板，复制为 `.env.docker` 后填值 |
| `src/main/resources/application-prod.yml.example` | 生产 profile 配置模板，复制为 `application-prod.yml` |

## 三、首次部署

```bash
cd projects/yuexia/05-development/backend

# 1) 准备生产配置（镜像内通过 SPRING_PROFILES_ACTIVE=prod 激活）
cp src/main/resources/application-prod.yml.example src/main/resources/application-prod.yml

# 2) 准备环境变量
cp .env.docker.example .env.docker
# 编辑 .env.docker，至少填写：DB_PASSWORD / JWT_SECRET / LLM_API_KEY

# 3) 构建并启动
docker compose --env-file .env.docker up -d --build
```

> 数据库初始化脚本 `init.sql` / `seed.sql` 会在 **MySQL 容器首次启动且数据卷为空** 时自动执行。
> 若已存在 `mysql-data` 数据卷，则不会重复执行，需手动导入或先 `docker compose down -v` 清空。

## 四、常用命令

```bash
# 查看状态
docker compose ps

# 查看后端日志（实时）
docker compose logs -f backend

# 重新构建后端（代码更新后）
docker compose up -d --build backend

# 停止（保留数据）
docker compose down

# 停止并删除数据卷（彻底清空 MySQL/Redis 数据）
docker compose down -v
```

## 五、访问

服务启动后：

- 基础地址：`http://<宿主机IP>:8080`
- 接口前缀：`/api`（context-path），完整路径形如 `http://<宿主机IP>:8080/api/v1/...`

## 六、环境变量清单

| 变量 | 说明 | 默认 |
|------|------|------|
| `MYSQL_ROOT_PASSWORD` | MySQL root 密码 | `root` |
| `DB_NAME` / `DB_USERNAME` / `DB_PASSWORD` | 业务库名 / 账号 / 密码 | `yuexia` |
| `DB_PORT` | MySQL 映射端口 | `3306` |
| `REDIS_PORT` | Redis 映射端口 | `6379` |
| `REDIS_PASSWORD` | Redis 密码（留空则无密码） | 空 |
| `SERVER_PORT` | 后端映射端口 | `8080` |
| `JAVA_OPTS` | JVM 参数 | `-XX:MaxRAMPercentage=75.0` |
| `LLM_PROTOCOL` / `LLM_BASE_URL` / `LLM_API_KEY` | LLM 协议 / 地址 / 密钥 | openai / 官方 / 空 |
| `LLM_MODEL_FREE` / `LLM_MODEL_PAID` | 免费 / 付费模型 | `gpt-4o-mini` / `gpt-4o` |
| `JWT_SECRET` | JWT 签名密钥（生产必填强随机值） | 空 |
| `JWT_EXPIRATION_MS` | Token 有效期 | `86400000` |

## 七、生产建议

- **不要对外暴露 MySQL / Redis 端口**：生产环境可删除 `docker-compose.yml` 中 mysql、redis 的 `ports` 映射，仅通过内部网络 `yuexia-net` 互访。
- **JWT_SECRET 必须替换**为强随机值，可用 `openssl rand -base64 48` 生成。
- **健康检查**：后端未引入 actuator，compose 中使用 TCP 端口探活；如需 `/actuator/health`，请在 `build.gradle.kts` 增加 `spring-boot-starter-actuator` 依赖后再调整 healthcheck。
- **资源限制**：可在 backend 服务下增加 `deploy.resources.limits` 约束 CPU / 内存。
- **反向代理**：建议在前面挂 Nginx / Traefik 处理 TLS 与域名。

## 八、常见问题

- **后端启动报连不上数据库**：compose 已配置 `depends_on: condition: service_healthy`，会等 MySQL 健康后再启动后端；若仍失败，检查 `.env.docker` 中 `DB_PASSWORD` 与 MySQL 容器是否一致。
- **修改了 init.sql 但未生效**：初始化脚本只在数据卷为空时执行，执行 `docker compose down -v` 后重新 `up` 即可。
- **镜像构建慢**：首次构建需下载 Gradle 依赖；后续未改依赖时会命中缓存层。
