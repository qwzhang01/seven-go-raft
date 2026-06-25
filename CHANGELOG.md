# 更新日志

本项目的所有重要变更都将记录在此文件中。

格式基于 [Keep a Changelog](https://keepachangelog.com/zh-CN/1.0.0/)，
版本号遵循 [语义化版本](https://semver.org/lang/zh-CN/)。

## [0.1.0] - 2026-06-25

首个开源版本（MVP）。

### 新增

- **认证**：微信登录、手机号验证码登录、JWT Token 刷新与登出
- **对话**：多角色沉浸式聊天、场景化系统提示词、上下文窗口管理与自动摘要
- **角色与场景**：角色列表、角色详情、角色状态文案
- **关系系统**：建立关系、关系列表、关系详情、删除关系
- **记忆系统**：角色对用户的长期记忆，记忆条目增改删
- **订阅与支付**：免费每日额度、付费套餐、订单与支付回调、取消订阅
- **设置**：通知设置、隐私设置、个人资料
- **安全**：敏感词过滤、内容审核、消息举报
- **推送**：推送 Token 注册
- **LLM 多协议适配**：支持 OpenAI / Anthropic 兼容协议，免费/付费区分模型
- **前端**：基于 Flutter 的 Repository-Provider 分层架构，Token 化设计系统
- **文档**：完整接口设计文档（34 个接口）、前后端 README

### 工程与协作

- **Docker 部署**：后端 `Dockerfile`（多阶段构建 + 非 root）、`docker-compose.yml`（MySQL + Redis + 后端）、部署指南
- **持续集成**：GitHub Actions 前后端 CI 工作流
- **社区文件**：Issue / PR 模板、`CONTRIBUTING.md`、`CODE_OF_CONDUCT.md`、`SECURITY.md`
- **文档**：系统架构文档 `docs/architecture.md`，根级与后端 README
- **测试**：后端冒烟测试占位

### 安全

- 移除所有示例配置中的真实凭据，改为环境变量占位
- 删除含真实凭据的构建产物（`build/` 目录）
- 新增 `application-dev.yml.example` / `application-prod.yml.example` / `.env.example` / `.env.docker.example` 配置模板
- 完善 `.gitignore` 与 `.dockerignore`，防止敏感配置入库或进入镜像
- 新增安全披露政策（`SECURITY.md`）

[0.1.0]: #
