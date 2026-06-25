import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'app.dart';
import 'data/repositories/auth_repository.dart';
import 'data/repositories/character_repository.dart';
import 'data/repositories/chat_repository.dart';
import 'data/repositories/settings_repository.dart';
import 'data/repositories/subscription_repository.dart';
import 'data/repositories/user_repository.dart';
import 'data/repositories/relation_repository.dart';
import 'data/repositories/memory_repository.dart';
import 'data/repositories/feedback_repository.dart';
import 'data/repositories/push_repository.dart';
import 'providers/auth_provider.dart';
import 'providers/character_provider.dart';
import 'providers/chat_provider.dart';
import 'providers/settings_provider.dart';
import 'providers/subscription_provider.dart';
import 'providers/user_provider.dart';
import 'providers/relation_provider.dart';
import 'providers/memory_provider.dart';
import 'services/api_client.dart';
import 'services/error_handler.dart';

/// 启动路由决策（在 runApp 之前执行）
///
/// 三条路径：
///   1. 已登录 → '/home'
///   2. 首次安装 → '/onboarding'
///   3. 非首次 + 未登录 → '/login'
///
/// iOS Keychain 在卸载后不会被清除，导致重装时 token 残留。
/// 利用 SharedPreferences（卸载即清）中的"已安装"标记来检测全新安装，
/// 若为全新安装则清除 Keychain 残留数据。
Future<String> _decideInitialRoute() async {
  try {
    debugPrint('[Main] 开始路由决策...');

    // 1. 检测是否全新安装（SharedPreferences 卸载即清，Keychain 不清）
    final prefs = await SharedPreferences.getInstance();
    final freshInstall = prefs.getBool('app_installed') != true;

    if (freshInstall) {
      debugPrint('[Main] 检测到全新安装，清除残留登录态...');
      await apiClient.clearToken(); // 清除 Keychain 残留 token
      await prefs.setBool('app_installed', true); // 标记已安装
    }

    // 2. 初始化 ApiClient（从安全存储读取 token）
    await apiClient.init();
    debugPrint('[Main] ApiClient 初始化完成, isAuthenticated=${apiClient.isAuthenticated}');

    // 3. 已登录 → 直接进首页
    if (apiClient.isAuthenticated) {
      debugPrint('[Main] 已登录 → 跳首页');
      return '/home';
    }

    // 4. 未登录 → 检查是否首次安装
    final onboardingDone = prefs.getBool('onboarding_done') ?? false;
    debugPrint('[Main] onboardingDone=$onboardingDone');

    if (onboardingDone) {
      debugPrint('[Main] 非首次 → 跳登录页');
      return '/login';
    } else {
      debugPrint('[Main] 首次安装 → 跳引导页');
      return '/onboarding';
    }
  } catch (e, stack) {
    debugPrint('[Main] 启动路由决策异常: $e');
    debugPrint('[Main] 堆栈: $stack');
    // 初始化失败时，降级到引导页
    return '/onboarding';
  }
}

void main() {
  ErrorHandler.runAppGuarded(() async {
    WidgetsFlutterBinding.ensureInitialized();
    ErrorHandler.setup();
    initApiClient();
    SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
    SystemChrome.setSystemUIOverlayStyle(
      const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.dark,
      ),
    );

    // 在 runApp 前完成路由决策
    final initialRoute = await _decideInitialRoute();

    runApp(
      MultiProvider(
        providers: [
        // Repositories — shared API layer
        Provider<AuthRepository>(create: (_) => AuthRepositoryImpl(apiClient: apiClient)),
        Provider<UserRepository>(create: (_) => UserRepositoryImpl(apiClient: apiClient)),
        Provider<CharacterRepository>(create: (_) => CharacterRepositoryImpl(apiClient: apiClient)),
        Provider<ChatRepository>(create: (_) => ChatRepositoryImpl(apiClient: apiClient)),
        Provider<SubscriptionRepository>(create: (_) => SubscriptionRepositoryImpl(apiClient: apiClient)),
        Provider<SettingsRepository>(create: (_) => SettingsRepositoryImpl(apiClient: apiClient)),
        Provider<RelationRepository>(create: (_) => RelationRepositoryImpl(apiClient: apiClient)),
        Provider<MemoryRepository>(create: (_) => MemoryRepositoryImpl(apiClient: apiClient)),
        Provider<FeedbackRepository>(create: (_) => FeedbackRepositoryImpl(apiClient: apiClient)),
        Provider<PushRepository>(create: (_) => PushRepositoryImpl(apiClient: apiClient)),

        // Providers — UI state management (depend on Repositories)
        ChangeNotifierProvider<AuthProvider>(
          create: (context) => AuthProvider(
            authRepository: context.read<AuthRepository>(),
          ),
        ),
        ChangeNotifierProvider<UserProvider>(
          create: (context) => UserProvider(
            userRepository: context.read<UserRepository>(),
          ),
        ),
        ChangeNotifierProvider<CharacterProvider>(
          create: (context) => CharacterProvider(
            characterRepository: context.read<CharacterRepository>(),
          ),
        ),
        ChangeNotifierProvider<ChatProvider>(
          create: (context) => ChatProvider(
            chatRepository: context.read<ChatRepository>(),
          ),
        ),
        ChangeNotifierProvider<SubscriptionProvider>(
          create: (context) => SubscriptionProvider(
            subscriptionRepository: context.read<SubscriptionRepository>(),
          ),
        ),
        ChangeNotifierProvider<SettingsProvider>(
          create: (context) => SettingsProvider(
            settingsRepository: context.read<SettingsRepository>(),
          ),
        ),
        ChangeNotifierProvider<RelationProvider>(
          create: (context) => RelationProvider(
            relationRepository: context.read<RelationRepository>(),
          ),
        ),
        ChangeNotifierProvider<MemoryProvider>(
          create: (context) => MemoryProvider(
            memoryRepository: context.read<MemoryRepository>(),
          ),
        ),
      ],
      child: YuexiaApp(initialRoute: initialRoute),
    ),
  );
  });
}
