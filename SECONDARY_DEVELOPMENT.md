<div align="center">

# 月下 · 二次开发指南（Secondary Development Guide）

**从 0 到 1 在月下之上构建你自己的 AI 角色陪伴产品**

</div>

---

## 目录

- [一、写在前面](#一写在前面)
- [二、整体架构总览](#二整体架构总览)
- [三、后端二开](#三后端二开)
  - [3.1 分层约定与调用链](#31-分层约定与调用链)
  - [3.2 统一响应与错误码](#32-统一响应与错误码)
  - [3.3 实战：新增一个业务模块](#33-实战新增一个业务模块完整-7-步)
  - [3.4 接入一个新的 LLM 协议（核心扩展点）](#34-接入一个新的-llm-协议核心扩展点)
  - [3.5 鉴权与上下文](#35-鉴权与上下文)
  - [3.6 定时任务](#36-定时任务)
- [四、前端二开](#四前端二开)
  - [4.1 分层约定与数据流](#41-分层约定与数据流)
  - [4.2 实战：新增一个业务页面](#42-实战新增一个业务页面完整-6-步)
  - [4.3 ApiClient 与全局错误处理](#43-apiclient-与全局错误处理)
  - [4.4 路由与导航](#44-路由与导航)
  - [4.5 设计系统（Design Tokens）](#45-设计系统design-tokens)
- [五、常见二开场景速查](#五常见二开场景速查)
- [六、最佳实践与注意事项](#六最佳实践与注意事项)

---

## 一、写在前面

本文面向**已经能把月下跑起来**（参见 [README.md](./README.md)）、希望在其基础上做定制开发的工程师。文章不重复环境搭建，而是聚焦于：

> **这套代码的「约定」是什么？我加功能时，应该把代码放在哪、怎么放，才能与原有架构保持一致。**

月下的工程结构非常「教科书」，遵循清晰的分层约定。只要理解了一条业务链路，其余模块都是同构的，照葫芦画瓢即可。建议你先通读本文，再动手。

二开有三种典型程度，按改动量从小到大：

| 程度 | 典型需求 | 改动范围 |
|------|----------|----------|
| **配置级** | 换模型、改额度、改人设/场景 | 改 `application-dev.yml`、`seed.sql`、提示词 |
| **扩展级** | 加一个新业务模块、接入新 LLM 协议、加一个页面 | 按分层新增类/文件，不动原有代码 |
| **改造级** | 改鉴权方式、换数据库、改通信协议（WebSocket/SSE 流式） | 触及 config / security 等基础设施 |

本文重点讲解**扩展级**，因为它最常见且最能体现架构约定。

---

## 二、整体架构总览

```
┌────────────────────────────┐        ┌──────────────────────────────────┐
│      Flutter 前端           │        │         Spring Boot 后端          │
│                            │        │                                  │
│  Page (UI)                 │        │  Controller  (/api/v1/**)        │
│    ↓ context.read/watch    │        │      ↓                           │
│  Provider (ChangeNotifier) │  HTTP  │  Service (接口) → ServiceImpl    │
│    ↓                       │ ─────► │      ↓                           │
│  Repository (接口+Impl)    │  JSON  │  Mapper (MyBatis-Plus)           │
│    ↓                       │ ◄───── │      ↓                           │
│  ApiClient (单例)          │ Api    │  Entity ←→ MySQL / Redis         │
│                            │Response │                                  │
└────────────────────────────┘        │  LLM 适配层：Adapter + Factory   │
                                       └──────────────┬───────────────────┘
                                                      ↓
                                          OpenAI / Anthropic 兼容 LLM
```

两端都采用**严格分层 + 面向接口编程**：

- **后端**：`Controller → Service(接口) → ServiceImpl → Mapper → Entity`，LLM 调用走独立的「协议适配层」。
- **前端**：`Page → Provider → Repository(接口) → ApiClient`，依赖通过构造函数注入。

记住这两条链路，二开就成功了一半。

---

## 三、后端二开

> 源码根包：`backend/src/main/java/com/yuexia`
> 启动类：`YuexiaApplication`（已开启 `@EnableAsync @EnableCaching`，`@MapperScan("com.yuexia.mapper")`）
> 接口统一前缀：`/api`（context-path）+ `/v1/**`（Controller 映射）

### 3.1 分层约定与调用链

以「**发送一条聊天消息**」为例，看清各层职责边界：

```
ChatMessageController.sendMessage()      ← 接收 HTTP 请求、参数校验、取当前 userId
        ↓
ChatMessageService.send()  (接口)         ← 定义契约
        ↓
ChatMessageServiceImpl                    ← 业务编排：校验额度 → 存用户消息 →
        ├→ ChatMessageMapper.insert()        组装上下文 → 调 LlmService → 存 AI 回复 →
        ├→ SensitiveWordService                更新关系/记忆
        ├→ LlmService.chat()  →  LlmProtocolAdapterFactory → 具体 Adapter
        └→ MemoryService / RelationService
        ↓
返回 ApiResponse<ChatMessageVO>
```

各层铁律：

| 层 | 该做什么 | 不该做什么 |
|----|----------|-----------|
| Controller | 接参、转发、取 `UserContext` 里的 userId、包装返回 | ❌ 写业务逻辑、❌ 直接调 Mapper |
| Service 接口 | 只声明方法签名 | ❌ 写实现 |
| ServiceImpl | 业务编排、事务、跨 Mapper 协作 | ❌ 处理 HTTP 细节 |
| Mapper | 纯数据访问（继承 `BaseMapper<T>`） | ❌ 写业务判断 |
| Entity | `@TableName` 映射数据库表 | ❌ 混入 DTO 字段 |
| DTO/VO | 请求/响应专用，与 Entity 解耦 | ❌ 直接把 Entity 暴露给前端 |

### 3.2 统一响应与错误码

所有接口返回统一的 `ApiResponse<T>`（`dto/ApiResponse.java`）：

```json
{ "code": 0, "message": "success", "data": { ... } }
```

- `code = 0` 表示成功，非 0 为业务错误码。
- 用静态工厂方法构造：`ApiResponse.ok(data)`、`ApiResponse.error(ErrorCode.XXX)`。
- 分页统一用内部类 `ApiResponse.PageResult<T>`（含 `items / total / page / pageSize / hasMore`）。
- 错误码集中在 `exception/ErrorCode` 枚举，业务异常抛 `BusinessException`，由 `GlobalExceptionHandler` 统一捕获并转成 `ApiResponse.error(...)`。

**二开约定**：新增业务错误时，先在 `ErrorCode` 枚举里登记一个码，再在 ServiceImpl 里 `throw new BusinessException(ErrorCode.XXX)`，**不要**在 Controller 里手写 try-catch 拼 JSON。

### 3.3 实战：新增一个业务模块（完整 7 步）

假设要做一个「**角色礼物（Gift）**」功能：用户可以给角色送礼物，送礼后提升好感度。下面是与现有架构完全同构的标准流程。

**Step 1 — 建表**
在 `resources/db/init.sql` 追加 `gift` 与 `user_gift_record` 表；可选地在 `seed.sql` 放几条礼物种子数据。

**Step 2 — Entity**（`entity/Gift.java`）

```java
@Data
@TableName("gift")
public class Gift {
    @TableId(type = IdType.AUTO)
    private Long id;
    private String name;
    private Integer price;       // 价格（钻石）
    private Integer affinity;    // 增加的好感度
    private String iconUrl;
    private LocalDateTime createdAt;
}
```

**Step 3 — Mapper**（`mapper/GiftMapper.java`）

```java
@Mapper
public interface GiftMapper extends BaseMapper<Gift> {
    // 简单 CRUD 由 BaseMapper 提供；复杂查询用 @Select 自定义
}
```

**Step 4 — DTO/VO**（`dto/`）
新建请求体 `SendGiftRequest`（giftId、characterId）与响应体 `GiftVO`，**不要直接返回 Entity**。

**Step 5 — Service 接口 + 实现**

```java
// service/GiftService.java
public interface GiftService {
    List<GiftVO> listGifts();
    void sendGift(Long userId, SendGiftRequest req);
}

// service/impl/GiftServiceImpl.java
@Service
@RequiredArgsConstructor
public class GiftServiceImpl implements GiftService {
    private final GiftMapper giftMapper;
    private final RelationService relationService;   // 复用已有服务提升好感度

    @Override
    public List<GiftVO> listGifts() {
        return giftMapper.selectList(null).stream().map(this::toVO).toList();
    }

    @Override
    @Transactional
    public void sendGift(Long userId, SendGiftRequest req) {
        Gift gift = giftMapper.selectById(req.getGiftId());
        if (gift == null) throw new BusinessException(ErrorCode.GIFT_NOT_FOUND);
        // 1) 扣钻石（调用订阅/钱包服务） 2) 写赠送记录 3) 提升好感度
        relationService.addAffinity(userId, req.getCharacterId(), gift.getAffinity());
    }
}
```

**Step 6 — Controller**（`controller/GiftController.java`）

```java
@RestController
@RequestMapping("/v1/gifts")
@RequiredArgsConstructor
public class GiftController {
    private final GiftService giftService;

    @GetMapping
    public ApiResponse<List<GiftVO>> list() {
        return ApiResponse.ok(giftService.listGifts());
    }

    @PostMapping("/send")
    public ApiResponse<Void> send(@RequestBody @Valid SendGiftRequest req) {
        Long userId = UserContext.getUserId();   // 从 ThreadLocal 取当前用户
        giftService.sendGift(userId, req);
        return ApiResponse.ok();
    }
}
```

**Step 7 — 错误码登记**
在 `ErrorCode` 枚举里加 `GIFT_NOT_FOUND(40010, "礼物不存在")` 等。

完成。整个过程**没有改动任何原有代码**，只是按约定新增了一组同构的类。这就是良好分层架构的价值。

### 3.4 接入一个新的 LLM 协议（核心扩展点）

这是月下最值得学习的设计。LLM 调用被抽象为「**适配器接口 + 多实现 + 工厂**」（策略模式），位于 `service/llm/`：

```java
// 适配器接口：LlmProtocolAdapter.java
public interface LlmProtocolAdapter {
    String chat(LlmProperties config, String model, List<LlmMessage> messages);
}
```

现有两个实现：`OpenAiProtocolAdapter`、`AnthropicProtocolAdapter`。工厂根据枚举选择实现：

```java
// LlmProtocolAdapterFactory.java —— 由 enum 映射到具体 Adapter
public LlmProtocolAdapter getAdapter(LlmProtocol protocol) { ... }
```

**假设要接入一个新协议（如 Google Gemini）**，只需三步，且不影响任何业务代码：

**Step 1 — 扩展枚举**（`config/LlmProtocol.java`）

```java
public enum LlmProtocol { OPENAI, ANTHROPIC, GEMINI }   // 新增 GEMINI
```

**Step 2 — 新增适配器实现**（`service/llm/GeminiProtocolAdapter.java`）

```java
@Component
public class GeminiProtocolAdapter implements LlmProtocolAdapter {
    @Override
    public String chat(LlmProperties config, String model, List<LlmMessage> messages) {
        // 1) 把通用 LlmMessage 转成 Gemini 的请求格式
        // 2) 用 HttpClient 调用 Gemini API
        // 3) 解析响应，返回纯文本回复
        return geminiReplyText;
    }
}
```

**Step 3 — 在工厂里登记映射**（`LlmProtocolAdapterFactory` 构造函数）

```java
} else if (adapter instanceof GeminiProtocolAdapter) {
    adapters.put(LlmProtocol.GEMINI, adapter);
}
```

> 进阶建议：当前工厂用 `instanceof` 做映射，协议多了会变长。可让 `LlmProtocolAdapter` 接口增加一个 `LlmProtocol supports()` 方法，工厂遍历时按 `adapter.supports()` 注册，从而做到**新增协议零改工厂**。这是一个很好的二开优化点。

最后，在配置里把协议切过去即可（`application-dev.yml`）：

```yaml
llm:
  protocol: GEMINI
  base-url: https://generativelanguage.googleapis.com/...
  api-key: ${LLM_API_KEY}
  model-free: gemini-1.5-flash
  model-paid: gemini-1.5-pro
```

业务层 `LlmService` 完全无感知——它只依赖接口和工厂，这正是面向接口编程的威力。

### 3.5 鉴权与上下文

- JWT 鉴权在 `security/` 包，通过过滤器解析 token，把 userId 写入 `common/context/UserContext`（ThreadLocal）。
- 业务代码取当前用户：`Long userId = UserContext.getUserId();`，**无需**从 Controller 参数层层传递。
- 白名单接口（如登录 `/v1/auth/**`、支付回调 `/v1/subscriptions/callback`）在 Security 配置中放行。
- 链路追踪：`common/filter/TraceIdFilter` 为每个请求生成 traceId 写入 MDC，便于日志排查。

**二开提示**：若新增接口需要免登录访问，记得在 Security 配置的 `permitAll()` 白名单里加上路径，否则会被拦截返回 401。

### 3.6 定时任务

定时任务在 `scheduler/` 包，如 `DailyResetScheduler`（每日重置免费对话额度）。新增定时任务：建一个 `@Component` 类，方法加 `@Scheduled(cron = "...")` 即可（启动类已隐含调度能力，若未开启则补 `@EnableScheduling`）。

---

## 四、前端二开

> 源码根目录：`frontend/lib`
> 入口：`main.dart`（DI 装配）+ `app.dart`（路由 + 主题）
> 核心依赖：`provider`、`go_router`、`http`、`flutter_secure_storage`

### 4.1 分层约定与数据流

四层结构，依赖通过**构造函数注入**：

```
Page (StatefulWidget)
   │  context.read<XxxProvider>() 调方法 / context.watch 监听状态
   ▼
Provider (ChangeNotifier)   ← 持有 isLoading / errorMessage 等 UI 状态
   │  调 Repository 接口
   ▼
Repository (abstract + Impl) ← 解析 JSON → Model
   │  调 apiClient.get/post
   ▼
ApiClient (单例)            ← 统一处理 baseUrl / token / 错误
```

以聊天为例，链路文件分别是：`pages/chat_page.dart` → `providers/chat_provider.dart` → `data/repositories/chat_repository.dart` → `services/api_client.dart` → `models/chat_message.dart`。

Provider 的标准写法约定（务必遵守）：

```dart
class XxxProvider extends ChangeNotifier {
  final XxxRepository _repo;
  XxxProvider({required XxxRepository repository}) : _repo = repository;

  bool isLoading = false;
  String? errorMessage;

  Future<void> load() async {
    isLoading = true; errorMessage = null; notifyListeners();
    try {
      // ... 调 _repo
    } on ApiException catch (e) {
      errorMessage = e.message;
    } catch (e) {
      errorMessage = e.toString();
    } finally {
      isLoading = false; notifyListeners();   // 首尾都要 notifyListeners
    }
  }
}
```

### 4.2 实战：新增一个业务页面（完整 6 步）

延续后端的「礼物」例子，前端加一个「**礼物商城**」页面。

**Step 1 — Model**（`models/gift.dart`）

```dart
class Gift {
  final int id;
  final String name;
  final int price;
  final int affinity;
  final String iconUrl;

  Gift({required this.id, required this.name, required this.price,
        required this.affinity, required this.iconUrl});

  factory Gift.fromJson(Map<String, dynamic> json) => Gift(
        id: json['id'],
        name: json['name'],
        price: json['price'],
        affinity: json['affinity'],
        iconUrl: json['iconUrl'],
      );
}
```

**Step 2 — Repository**（`data/repositories/gift_repository.dart`，接口 + 实现）

```dart
abstract class GiftRepository {
  Future<List<Gift>> listGifts();
  Future<void> sendGift(int giftId, String characterId);
}

class GiftRepositoryImpl implements GiftRepository {
  final ApiClient apiClient;
  GiftRepositoryImpl({required this.apiClient});

  @override
  Future<List<Gift>> listGifts() async {
    final data = await apiClient.get('/v1/gifts');     // 返回 data 字段
    return (data as List).map((e) => Gift.fromJson(e)).toList();
  }

  @override
  Future<void> sendGift(int giftId, String characterId) async {
    await apiClient.post('/v1/gifts/send',
        body: {'giftId': giftId, 'characterId': characterId});
  }
}
```

**Step 3 — Provider**（`providers/gift_provider.dart`）
按 4.1 的标准模板写，持有 `List<Gift> gifts`、`isLoading`、`errorMessage`。

**Step 4 — 在 `main.dart` 注册依赖**
在 `MultiProvider` 中追加（注意 Repository → Provider 的注入顺序）：

```dart
ChangeNotifierProvider(
  create: (_) => GiftProvider(
    repository: GiftRepositoryImpl(apiClient: apiClient),
  ),
),
```

**Step 5 — Page**（`pages/gift_shop_page.dart`）

```dart
class GiftShopPage extends StatefulWidget { ... }

class _GiftShopPageState extends State<GiftShopPage> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<GiftProvider>().load();   // 进页面即加载
    });
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<GiftProvider>();
    if (provider.isLoading) return const Center(child: CircularProgressIndicator());
    // 用 YueCard / YuePrimaryButton 等已有组件搭 UI
    return Scaffold( ... );
  }
}
```

**Step 6 — 注册路由**（`app.dart`）
在 GoRouter 的 `routes` 里加一条（建议挂在 `/home` 子路由下）：

```dart
GoRoute(
  path: 'gift-shop/:characterId',
  builder: (_, state) =>
      GiftShopPage(characterId: state.pathParameters['characterId']!),
),
```

页面内用 `context.push('/home/gift-shop/$characterId')` 跳转即可。

### 4.3 ApiClient 与全局错误处理

`services/api_client.dart` 是单例 `apiClient`，统一负责：

- **baseUrl**：默认 `http://127.0.0.1:8080/api`（Android 模拟器改 `10.0.2.2`）。
- **token**：登录后存入 `flutter_secure_storage`，每次请求自动加到 `Authorization` 头；`apiClient.isAuthenticated` 判断登录态。
- **统一解包**：自动解析 `ApiResponse`，`code != 0` 时抛出 `ApiException(message)`；网络层异常也归一化。
- **401 处理**：在 `app.dart` 里注册了 `ErrorHandler.onUnauthorized`，token 失效时全局跳转 `/login`（GoRouter 的 `redirect` 也做了兜底）。

**二开约定**：所有网络请求一律走 `apiClient`，**不要**在 Repository 里直接 new `http.Client`，否则会丢失 token 注入和统一错误处理。

### 4.4 路由与导航

路由集中在 `app.dart` 的 `GoRouter`（**没有**独立 router 目录）。结构是嵌套式：`/onboarding`、`/login`、`/home`，业务页挂在 `/home` 下（如 `/home/chat/:characterId`、`/home/my/settings/...`）。新增页面照上面 Step 6 在对应层级追加 `GoRoute` 即可。

### 4.5 设计系统（Design Tokens）

`theme/` 目录定义了一套设计 token，二开时**务必复用**，避免硬编码颜色和尺寸：

| 文件 | 类 | 用途 |
|------|-----|------|
| `colors.dart` | `YueColors` | 主题色、背景、文字色 |
| `spacing.dart` | `YueSpacing` / `YueRadius` | 间距、圆角 |
| `typography.dart` | `YueTypography` | 字号、字重 |
| `app_theme.dart` | `AppTheme.light` | 组装成 `ThemeData` |

可复用组件在 `widgets/`，如按钮 `YuePrimaryButton`、卡片 `YueCard`、输入框 `YueTextField`、底部弹窗 `YueBottomSheet`、子页 AppBar `YueSubPageAppBar` 等。新页面尽量用这些组件拼装，风格自然统一。

---

## 五、常见二开场景速查

| 想做什么 | 改哪里 | 难度 |
|----------|--------|------|
| 换 LLM 模型 | `application-dev.yml` 的 `llm.model-free/paid` | ⭐ |
| 接入新 LLM 协议（Gemini 等） | `LlmProtocol` 枚举 + 新 Adapter + 工厂登记 | ⭐⭐ |
| 改免费对话额度 | 额度配置 + `DailyResetScheduler` | ⭐ |
| 新增/修改角色、场景、人设 | `seed.sql` + 系统提示词（`SystemPromptService`） | ⭐ |
| 加一个后端业务模块 | 按 3.3 的 7 步同构新增 | ⭐⭐ |
| 加一个前端页面 | 按 4.2 的 6 步同构新增 | ⭐⭐ |
| 新增免登录接口 | Security 白名单 `permitAll()` | ⭐⭐ |
| 改聊天为流式输出（SSE/WebSocket） | 改 LlmService + Controller + 前端 ApiClient | ⭐⭐⭐ |
| 换数据库（如 PostgreSQL） | 依赖 + 方言 + `init.sql` 语法适配 | ⭐⭐⭐ |
| 自定义敏感词策略 | `SensitiveWordService` 实现 | ⭐⭐ |

---

## 六、最佳实践与注意事项

1. **顺着架构走，别逆着写**。后端「Controller→Service→Mapper」、前端「Page→Provider→Repository→ApiClient」的分层是底线，跨层调用（如 Controller 直接调 Mapper、Page 直接调 ApiClient）会让代码迅速腐化。
2. **面向接口扩展**。LLM 适配、Repository 都用「接口 + 实现」，新增能力优先新增实现类，尽量不改原有类（开闭原则）。
3. **DTO/VO 与 Entity 解耦**。永远不要把数据库 Entity 直接返回给前端，避免泄露字段、也方便接口演进。
4. **统一返回与错误码**。后端一律 `ApiResponse`，错误走 `ErrorCode` + `BusinessException`；前端一律 `apiClient` + `ApiException`。
5. **敏感信息走环境变量**。新增配置项延续 `${ENV_VAR}` 写法，模板更新到 `application-dev.yml.example` 与 `.env.example`，切勿提交真实密钥。
6. **复用设计 token 与公共组件**。前端新页面用 `YueColors / YueSpacing / YueTypography` 和 `widgets/` 下的组件，保证视觉一致。
7. **改完同步文档**。新增接口同步 `backend/docs/api-design.md`；新增模块在 [README.md](./README.md) 的目录结构里补一笔。
8. **善用上下文工具**。后端取当前用户用 `UserContext.getUserId()`，排查问题用 traceId；不要再手动透传 userId。

---

<div align="center">
<sub>顺着月下的架构脉络生长，你的功能就会像原生的一样自然 🌙</sub>
</div>
