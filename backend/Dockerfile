# ── 构建阶段 ──
FROM gradle:8.7-jdk17 AS builder
WORKDIR /app
# 先拷贝依赖描述，利用 Docker 层缓存
COPY build.gradle.kts settings.gradle.kts gradle.properties ./
COPY gradle ./gradle
# 拷贝源码并构建
COPY src ./src
RUN gradle clean bootJar --no-daemon

# ── 运行阶段 ──
FROM eclipse-temurin:17-jre-jammy
WORKDIR /app

# 创建非 root 用户运行
RUN groupadd -r yuexia && useradd -r -g yuexia yuexia

# 复制构建产物
COPY --from=builder /app/build/libs/*.jar app.jar
RUN chown yuexia:yuexia app.jar

# 时区与运行参数
ENV TZ=Asia/Shanghai \
    JAVA_OPTS="-XX:MaxRAMPercentage=75.0" \
    SPRING_PROFILES_ACTIVE=prod \
    SERVER_PORT=8080

USER yuexia
EXPOSE 8080

# 通过环境变量注入敏感配置（见 .env.docker.example）
ENTRYPOINT ["sh", "-c", "java $JAVA_OPTS -jar app.jar --server.port=${SERVER_PORT}"]
