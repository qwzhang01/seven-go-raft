import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'services/api_client.dart';
import 'services/error_handler.dart';
import 'theme/app_theme.dart';
import 'pages/onboarding_page.dart';
import 'pages/login_page.dart';
import 'pages/home_page.dart';
import 'pages/chat_page.dart';
import 'pages/character_profile_page.dart';
import 'pages/my_page.dart';
import 'pages/settings_page.dart';
import 'pages/phone_binding_page.dart';
import 'pages/privacy_settings_page.dart';
import 'pages/notification_settings_page.dart';
import 'pages/about_page.dart';
import 'pages/feedback_page.dart';
import 'pages/edit_profile_page.dart';
import 'pages/subscription_page.dart';
import 'pages/user_agreement_page.dart';
import 'pages/privacy_policy_page.dart';

/// 月下 App 根节点
/// 路由 + 主题绑定
class YuexiaApp extends StatelessWidget {
  final String initialRoute;

  const YuexiaApp({super.key, required this.initialRoute});

  @override
  Widget build(BuildContext context) {
    // 注入 401 跳转登录回调
    ErrorHandler.onUnauthorized = () {
      _router.go('/login');
    };

    return MaterialApp.router(
      title: '月下',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      routerConfig: _router,
    );
  }

  GoRouter get _router => GoRouter(
    initialLocation: initialRoute,
    redirect: (context, state) {
      // 401 全局拦截：已登录态但 token 失效时，跳转登录页
      if (!apiClient.isAuthenticated &&
          state.matchedLocation != '/login' &&
          state.matchedLocation != '/onboarding') {
        return '/login';
      }
      return null;
    },
    routes: [
      GoRoute(
        path: '/onboarding',
        builder: (_, __) => const OnboardingPage(),
      ),
      GoRoute(
        path: '/login',
        builder: (_, __) => const LoginPage(),
      ),
      GoRoute(
        path: '/home',
        builder: (_, __) => const HomePage(),
        routes: [
          GoRoute(
            path: 'chat/:characterId',
            builder: (_, state) => ChatPage(
              characterId: state.pathParameters['characterId']!,
            ),
          ),
          GoRoute(
            path: 'profile/:characterId',
            builder: (_, state) => CharacterProfilePage(
              characterId: state.pathParameters['characterId']!,
            ),
          ),
      GoRoute(
            path: 'my',
            builder: (_, __) => const MyPage(),
            routes: [
              GoRoute(
                path: 'settings',
                builder: (_, __) => const SettingsPage(),
                routes: [
                  GoRoute(
                    path: 'phone-binding',
                    builder: (_, __) => const PhoneBindingPage(),
                  ),
                  GoRoute(
                    path: 'privacy',
                    builder: (_, __) => const PrivacySettingsPage(),
                  ),
                  GoRoute(
                    path: 'notifications',
                    builder: (_, __) => const NotificationSettingsPage(),
                  ),
                  GoRoute(
                    path: 'edit-profile',
                    builder: (_, __) => const EditProfilePage(),
                  ),
                  GoRoute(
                    path: 'about',
                    builder: (_, __) => const AboutPage(),
                  ),
                  GoRoute(
                    path: 'feedback',
                    builder: (_, __) => const FeedbackPage(),
                  ),
                  GoRoute(
                    path: 'subscription',
                    builder: (_, __) => const SubscriptionPage(),
                  ),
                  GoRoute(
                    path: 'user-agreement',
                    builder: (_, __) => const UserAgreementPage(),
                  ),
                  GoRoute(
                    path: 'privacy-policy',
                    builder: (_, __) => const PrivacyPolicyPage(),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    ],
  );
}
