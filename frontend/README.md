# 月下 · 前端代码库

> **月下有酒，陪你天涯一味** — AI 角色陪伴聊天应用前端

## 项目概述

月下是一款 AI 角色陪伴聊天应用，用户可以与多位性格迥异的虚拟角色进行沉浸式对话。前端基于 **Flutter** 构建，采用 **Repository-Provider** 分层架构，遵循 **关注点分离** 和 **单向数据流** 原则，确保代码可维护、可测试、可扩展。

### 技术栈

| 类别 | 技术 | 版本 |
|------|------|------|
| 框架 | Flutter | SDK ≥3.19.0 |
| 语言 | Dart | ≥3.3.0 |
| 状态管理 | Provider + ChangeNotifier | ^6.1.0 |
| 路由 | GoRouter | ^14.0.0 |
| 动画 | flutter_animate | ^4.3.0 |
| HTTP | Dart IO HttpClient（自封装 ApiClient） | — |
| 设计系统 | Material 3（YueTheme 自定义扩展） | — |

---

## 目录结构

```
lib/
├── main.dart                    # 应用入口：Provider 初始化 + 路由决策
├── app.dart                     # 应用根组件：GoRouter 路由配置
│
├── constants/                   # 常量集中管理
│   ├── app_constants.dart       #   应用级魔法数字（缓存大小等）
│   └── character_ids.dart       #   角色 ID 常量（集中管理，避免硬编码）
│
├── models/                      # 数据模型层（纯数据，无业务逻辑）
│   ├── character.dart           #   角色模型：4 个 MVP 角色定义
│   ├── chat_message.dart        #   聊天消息模型
│   ├── chat_session.dart        #   聊天会话模型（含 UI 展示字段）
│   ├── relation.dart            #   关系模型：关系状态 + 记忆条目
│   └── subscription_tier.dart   #   订阅套餐模型
│
├── data/
│   └── repositories/            # 仓库层（数据访问的唯一入口）
│       ├── auth_repository.dart       # 认证仓库接口 + 实现
│       ├── character_repository.dart  # 角色仓库接口 + 实现
│       ├── chat_repository.dart       # 聊天仓库接口 + 实现
│       └── subscription_repository.dart # 订阅仓库接口 + 实现
│
├── services/                    # 服务层（基础设施）
│   ├── api_client.dart          #   HTTP 客户端：token 管理、错误重试
│   └── error_handler.dart       #   全局错误处理：异常分类、用户提示
│
├── providers/                   # 状态管理层（ChangeNotifier）
│   ├── auth_provider.dart       #   认证状态
│   ├── character_provider.dart  #   角色列表 + 详情 + 状态文本
│   ├── chat_provider.dart       #   聊天会话 + 消息收发
│   └── subscription_provider.dart # 订阅状态 + 支付流程
│
├── pages/                       # 页面层（全屏 Scaffold）
│   ├── login_page.dart          #   登录页：微信一键登录 + 场景动画
│   ├── home_page.dart           #   首页：聊天列表
│   ├── plaza_page.dart          #   广场页：角色卡片堆叠
│   ├── chat_page.dart           #   聊天页：核心交互
│   ├── character_profile_page.dart # 角色档案页
│   └── subscription_page.dart   #   订阅会员页
│
├── widgets/                     # 组件层（可复用 UI 组件）
│   ├── bottom_nav.dart          #   底部导航栏
│   ├── chat_bubble.dart         #   聊天气泡
│   ├── character_avatar.dart    #   统一角色头像
│   ├── action_description.dart  #   AI 动作描述行
│   ├── scene_indicator.dart     #   场景标识条
│   ├── typing_indicator.dart    #   「正在输入…」跳动圆点
│   ├── yue_card.dart            #   统一卡片容器
│   ├── yue_primary_button.dart  #   统一主按钮
│   ├── yue_bottom_sheet.dart    #   统一底部弹窗
│   └── yue_sub_page_app_bar.dart # 二级页面统一 AppBar
│
├── theme/                       # 设计系统（token 化）
│   ├── app_theme.dart           #   Material 3 主题配置
│   ├── colors.dart              #   颜色系统
│   ├── spacing.dart             #   间距系统
│   └── typography.dart          #   字体系统
│
└── utils/                       # 工具函数
    └── time_format.dart         #   时间格式化（相对时间）
```

---

## 核心架构模式

### Repository-Provider 分层架构

```
┌─────────────┐
│   Pages      │  ← 全屏页面，仅组装 Widget，不含业务逻辑
├─────────────┤
│   Widgets    │  ← 可复用 UI 组件，仅渲染，数据来自 Provider
├─────────────┤
│  Providers   │  ← ChangeNotifier，持有状态 + 业务逻辑
├─────────────┤
│ Repositories │  ← 数据访问抽象层，接口 + 实现分离
├─────────────┤
│  Services    │  ← 基础设施：HTTP 客户端、错误处理
├─────────────┤
│   Models     │  ← 纯数据模型，fromJson/toJson，无业务逻辑
└─────────────┘
```

#### 各层职责

| 层 | 职责 | 依赖方向 | 关键约束 |
|----|------|----------|----------|
| **Pages** | 页面组装、路由导航 | 依赖 Widgets + Providers | 不含业务逻辑，状态通过 `Consumer` / `context.watch()` 获取 |
| **Widgets** | UI 渲染、用户交互 | 依赖 Providers（只读） | 不持有可变状态，通过回调触发 Provider 方法 |
| **Providers** | 状态持有、业务逻辑编排 | 依赖 Repositories | 单一 Provider 职责清晰，状态变更调用 `notifyListeners()` |
| **Repositories** | 数据获取抽象 | 依赖 Services | 接口与实现分离，便于 Mock 测试 |
| **Services** | HTTP 通信、全局错误处理 | 依赖 Models | ApiClient 是 HTTP 唯一出口 |
| **Models** | 数据结构定义 | 无外部依赖 | 纯数据，`fromJson`/`toJson` 序列化 |

### 单向数据流

```
用户操作 → Page/Widget 捕获事件
         → Provider 方法调用（含业务逻辑）
         → Repository 数据请求
         → ApiClient HTTP 请求
         → 后端 API

后端响应 → ApiClient 解析响应
         → Repository 转换为 Model
         → Provider 更新状态 + notifyListeners()
         → Widget rebuild（Consumer / context.watch()）
         → UI 更新
```

**关键原则**：
- 数据永远从 Provider **向下** 流向 Widget（通过 `context.watch()` / `Consumer`）
- 事件永远从 Widget **向上** 流向 Provider（通过方法调用 / 回调）
- Widget **永远不直接调用** ApiClient 或 Repository，必须通过 Provider 中转

---

## 设计系统

月下采用 **Token 化设计系统**，所有视觉属性通过 `theme/` 下的四个文件集中定义，杜绝散落在各页面中的硬编码值。

### 颜色系统 (`theme/colors.dart`)

```
YueColors
├── primary          # 主色（强调色，按钮/高亮）
├── primaryLight     # 主色浅色（渐变终点）
├── accent           # 点缀色（关系标签/徽章）
├── background       # 页面背景
├── surface          # 卡片/弹窗背景
├── surfaceWarm      # 场景标识条暖色背景
├── textPrimary      # 主文字
├── textSecondary    # 次文字
├── textTertiary     # 辅助文字（时间戳/指示器）
├── actionText       # 动作描述文字（暮色蓝灰）
├── divider          # 分割线
├── mask             # 阴影蒙版
└── danger           # 危险/错误色
```

### 间距系统 (`theme/spacing.dart`)

```
YueSpacing
├── xs   = 4.0
├── sm   = 8.0
├── md   = 12.0
├── lg   = 16.0
├── xl   = 20.0
├── xxl  = 24.0
└── xxxl = 32.0
```

**设计哲学**：所有间距必须使用 `YueSpacing` 常量，**禁止**使用 `8`、`16` 等裸数字。唯一例外是设计稿中有精确像素值要求的场景（如插画区域高度 `320`）。

### 圆角系统 (`theme/spacing.dart`)

```
YueRadius
├── sm   = 8.0
├── md   = 12.0
├── lg   = 16.0
└── full = 999.0  (pill 形状)
```

### 字体系统 (`theme/typography.dart`)

```
YueTypography
├── h1        # 34px, w700 — 品牌名
├── h2        # 24px, w700 — 区块标题
├── caption   # 14px, w400 — 副标题/说明
├── small     # 12px, w400 — 小字/协议
└── body      # 16px, w400 — 正文
```

### 统一组件

为消灭散落在多个页面中的重复 UI 模式，提取了以下统一组件：

| 组件 | 解决的重复模式 | 使用方式 |
|------|----------------|----------|
| `YueCard` | `Container(color: surface) + borderRadius + border` | `<YueCard child: ...>` |
| `YuePrimaryButton` | 全宽圆角 ElevatedButton（高度 52/44） | `<YuePrimaryButton text: '...' onPressed: ...>` |
| `YueBottomSheet` | 重复的拖拽条 + 圆角 + 背景色 | `showYueBottomSheet(context: ..., builder: ...)` |
| `YueSubPageAppBar` | 二级页面返回按钮样式不一 | `<YueSubPageAppBar title: '...'>` |
| `CharacterAvatar` | 角色头像尺寸/样式不统一 | `<CharacterAvatar icon: ... avatarColor: ... size: ...>` |
| `ActionDescription` | AI 动作行样式不一致 | `<ActionDescription text: '...'>` |
| `SceneIndicator` | 场景条样式散落 | `<SceneIndicator sceneName: ... atmosphere: ...>` |
| `TypingIndicator` | 「正在输入…」动画 | `<TypingIndicator>` |

---

## 状态管理

### Provider 清单

| Provider | 管理的状态 | 核心方法 | 依赖 |
|----------|------------|----------|------|
| `AuthProvider` | 登录状态、token | `wechatLogin()`, `phoneLogin()`, `logout()` | `AuthRepository` |
| `CharacterProvider` | 角色列表、选中角色、状态文本 | `fetchCharacters()`, `fetchDetail()`, `fetchStatus()` | `CharacterRepository` |
| `ChatProvider` | 当前会话、消息列表、发送状态 | `loadSession()`, `sendMessage()`, `regenerate()` | `ChatRepository` |
| `SubscriptionProvider` | 订阅状态、套餐列表 | `fetchStatus()`, `createOrder()`, `cancelSubscription()` | `SubscriptionRepository` |

### 初始化方式 (`main.dart`)

```dart
MultiProvider(
  providers: [
    ChangeNotifierProvider(create: (_) => AuthProvider(...)),
    ChangeNotifierProvider(create: (_) => CharacterProvider(...)),
    ChangeNotifierProvider(create: (_) => ChatProvider(...)),
    ChangeNotifierProvider(create: (_) => SubscriptionProvider(...)),
  ],
  child: const YueApp(),
)
```

### 状态读取方式

```dart
// 方式 1：Consumer（局部重建）
Consumer<CharacterProvider>(
  builder: (context, provider, _) => ...,
)

// 方式 2：context.watch()（Widget 内使用）
final characters = context.watch<CharacterProvider>().characters;

// 方式 3：context.read()（事件回调中使用，不触发重建）
onPressed: () => context.read<ChatProvider>().sendMessage(...)
```

---

## 路由系统

采用 **GoRouter** 实现声明式路由，配置在 `app.dart` 中。

### 路由表

| 路径 | 页面 | 说明 |
|------|------|------|
| `/login` | `LoginPage` | 登录页 |
| `/home` | `HomePage`（ShellRoute，含 BottomNav） | 首页壳 |
| `/home/chat/:characterId` | `ChatPage` | 聊天页（URL 参数传角色 ID） |
| `/home/profile/:characterId` | `CharacterProfilePage` | 角色档案页 |
| `/home/plaza` | `PlazaPage` | 广场页 |
| `/home/subscription` | `SubscriptionPage` | 订阅页 |

### 路由导航

```dart
// 声明式跳转
context.go('/home');
context.push('/home/chat/${character.id}');

// 带参数跳转
context.push('/home/chat/${character.id}', extra: {'firstMessage': ...});

// 返回
context.pop();
```

### 路由守卫

登录状态检查在 `main.dart` 的重定向逻辑中处理：
- 未登录 → 重定向到 `/login`
- 已登录 → 允许访问目标路由

---

## 错误处理

### 分层错误处理策略

```
ApiClient（最底层）
  → 捕获网络异常（SocketException、TimeoutException）
  → 统一转为 ApiException
  → 自动重试（401 → refreshToken → 重试一次）

Repository（中间层）
  → 捕获 ApiException
  → 转为业务语义错误，传递给 Provider

Provider（状态层）
  → 捕获所有异常
  → 设置 errorMessage 状态
  → notifyListeners()

Page/Widget（展示层）
  → 监听 errorMessage
  → 展示 SnackBar / 错误页面
```

### ApiException

```dart
class ApiException implements Exception {
  final String message;    // 用户可见消息
  final int? statusCode;   // HTTP 状态码
  final String? detail;    // 开发调试信息
}
```

---

## 代码组织原则与哲学

### 1. 关注点分离（Separation of Concerns）

每一层只做一件事：
- **Model** 只管数据结构
- **Repository** 只管数据获取
- **Provider** 只管状态和业务逻辑
- **Widget** 只管 UI 渲染
- **Page** 只管页面组装

**反模式**：在 Widget 中直接调用 ApiClient、在 Model 中写业务逻辑、在 Provider 中写 UI 代码。

### 2. 接口与实现分离（Interface Segregation）

所有 Repository 都遵循「接口 + 实现」分离模式：

```dart
abstract class ChatRepository {
  Future<List<ChatSession>> listSessions();
  // ...
}

class ChatRepositoryImpl implements ChatRepository {
  // 实际委托给 ApiClient
}
```

**好处**：
- Provider 只依赖抽象接口，不依赖具体实现
- 方便 Mock 测试（MockChatRepository）
- 未来替换数据源（如本地缓存）无需改动上层代码

### 3. Token 化设计系统（Design Token System）

所有视觉属性集中定义在 `theme/` 目录，**禁止硬编码**：

```dart
// ❌ 错误
padding: EdgeInsets.all(16),
color: Color(0xFFF5F5F5),

// ✅ 正确
padding: EdgeInsets.all(YueSpacing.lg),
color: YueColors.surface,
```

**原因**：当设计调整时，只需修改 `theme/` 下的一个文件，所有引用处自动更新。硬编码值则需逐文件搜索替换。

### 4. 统一组件优先（Shared Component First）

遇到重复 UI 模式时，**优先提取为共享组件**，而非复制粘贴：

- 发现 3+ 处相同模式 → 立即提取
- 命名带 `Yue` 前缀（如 `YueCard`、`YuePrimaryButton`），区别于 Flutter 内置组件
- 组件 API 设计遵循 Flutter 惯例（`child`、`onPressed`、`style` 等）

### 5. 常量集中管理（Centralized Constants）

魔法数字和硬编码值集中到 `constants/` 目录：

- `CharacterIds`：角色 ID 常量，避免代码中出现 `'1'`、`'2'` 等字符串比较
- `AppConstants`：应用级常量（缓存大小等），标注为 Mock 值便于后续替换

**原则**：如果某个值可能在多处引用或未来可能变更，就必须定义为常量。

### 6. 单一数据源（Single Source of Truth）

每个数据只有一个权威来源：

| 数据 | 唯一来源 | 消费者 |
|------|----------|--------|
| 角色列表 | `CharacterProvider.characters` | PlazaPage, HomePage |
| 聊天消息 | `ChatProvider.messages` | ChatPage, ChatBubble |
| 登录状态 | `AuthProvider.isAuthenticated` | 路由守卫, UI 条件渲染 |
| 订阅状态 | `SubscriptionProvider.status` | SubscriptionPage, ChatPage 配额提示 |

**反模式**：在多个地方存储同一份数据的副本，导致状态不一致。

### 7. 优雅降级（Graceful Degradation）

- API 数据缺失时使用默认值（`?? ''`、`?? 0`），而非崩溃
- 图片加载失败时显示占位符
- 网络异常时显示错误提示，保留本地已有数据
- 标注不确定的数据为"待确认"而非猜测

### 8. 命名规范（Naming Convention）

| 类别 | 规则 | 示例 |
|------|------|------|
| 文件名 | snake_case | `chat_provider.dart` |
| 类名 | PascalCase | `ChatProvider` |
| 私有类/变量 | 前缀 `_` | `_LoginPageState` |
| 常量 | PascalCase（类）或 camelCase（变量） | `YueSpacing.lg` / `characterIds` |
| 组件属性 | camelCase | `borderRadius`, `showShadow` |
| 布尔属性 | `is`/`has`/`show` 前缀 | `isLoading`, `hasRelation`, `showBorder` |

### 9. 设计意图文档化（Document Design Intent）

关键组件头部的 doc comment 记录了：
- **提取自哪些页面的重复模式**（如 `YueCard` 提取自 subscription_page, chat_page 等）
- **设计稿对齐信息**（如插画区域 320px、拖拽条 width 32 height 4）
- **与设计稿的对应关系**（如 `PlazaPage` — "与设计稿 app-preview.html 严格对齐"）

**目的**：让后续开发者理解"为什么这样写"，而不仅仅是"怎么写"。

---

## 开发指南

### 运行项目

```bash
# 获取依赖
flutter pub get

# 运行（开发模式）
flutter run

# 运行指定平台
flutter run -d macos
flutter run -d chrome
```

### 添加新页面

1. 在 `lib/pages/` 创建页面文件
2. 在 `app.dart` 的 GoRouter 中注册路由
3. 页面使用 `YueSubPageAppBar` 作为 AppBar
4. 页面内容使用 `YueCard` 作为容器
5. 操作按钮使用 `YuePrimaryButton`

### 添加新 Provider

1. 在 `lib/providers/` 创建 Provider 文件（`ChangeNotifier` 子类）
2. 在 `main.dart` 的 `MultiProvider` 中注册
3. Provider 依赖 Repository 接口（不是实现）
4. 状态变更后调用 `notifyListeners()`

### 添加新 API 接口

1. 在 `ApiClient` 中添加方法（`get`/`post`/`put`/`delete`）
2. 在对应 Repository 接口中声明方法
3. 在 Repository 实现中委托 ApiClient
4. 在 Provider 中调用 Repository 方法

### 编写测试

- Repository 层：Mock ApiClient，测试数据转换逻辑
- Provider 层：Mock Repository，测试业务逻辑和状态变更
- Widget 层：使用 `pumpWidget` 测试 UI 渲染和交互

---

## 项目依赖

核心依赖详见 `pubspec.yaml`，主要包括：

- `flutter` — UI 框架
- `provider` — 状态管理
- `go_router` — 声明式路由
- `flutter_animate` — 声明式动画

---

*最后更新：2026-06-20 05:22*