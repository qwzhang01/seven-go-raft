# 贡献指南

感谢你对 **月下（Under Moonlight）** 的关注！欢迎通过 Issue 和 Pull Request 参与改进。

## 开发环境

- **后端**：JDK 17+、MySQL 8.0+、Redis、Gradle
- **前端**：Flutter SDK 3.2+、Dart 3.2+

详细环境搭建见各子项目的 README：
- [后端 README](./backend/README.md)
- [前端 README](./frontend/README.md)

## 提交 Issue

提交 Issue 前请：

1. 搜索是否已有相同问题
2. 提供清晰的标题与复现步骤
3. 说明运行环境（OS、JDK / Flutter 版本）
4. 如为 Bug，附上错误日志（**请先脱敏，移除任何密钥、密码、Token**）

## 提交 Pull Request

1. Fork 本仓库并基于 `main` 创建特性分支：`git checkout -b feat/your-feature`
2. 保持提交粒度清晰，遵循下方提交信息规范
3. 确保代码可编译、已自测
4. 提交 PR 并在描述中说明改动内容与动机

### 提交信息规范

采用 [Conventional Commits](https://www.conventionalcommits.org/) 风格：

```
feat: 新增功能
fix: 修复缺陷
docs: 文档变更
style: 代码格式（不影响逻辑）
refactor: 重构
perf: 性能优化
test: 测试相关
chore: 构建/工具链等杂项
```

示例：`feat(chat): 支持消息重新生成`

## 代码规范

### 后端（Java）

- 遵循 Spring Boot 分层：Controller → Service(impl) → Mapper
- 业务异常统一抛 `BusinessException` + `ErrorCode`
- 接口返回统一 `ApiResponse<T>` 结构
- 敏感信息一律通过环境变量注入，禁止硬编码

### 前端（Dart / Flutter）

- 遵循 Repository-Provider 分层架构
- 视觉属性使用 `theme/` 下的设计 token，禁止硬编码颜色/间距
- 命名遵循：文件 snake_case、类 PascalCase
- 详见 [前端 README · 代码组织原则](./frontend/README.md)

## 安全须知（重要）

⚠️ **任何提交都不得包含真实凭据**，包括但不限于：

- 数据库 / Redis 密码
- LLM API Key
- JWT 密钥
- 真实用户数据

如需本地配置，请复制 `application-dev.yml.example` 为 `application-dev.yml`（已被 `.gitignore` 忽略）后填写。

## 行为准则

请保持友善、尊重与专业。我们欢迎各种背景的贡献者共同建设社区。
