/// 月下 · 全局错误处理
///
/// 集中管理三类错误：
///   1. Flutter 框架错误（布局溢出等）→ FlutterError.onError
///   2. 未捕获的异步错误 → PlatformDispatcher.onError
///   3. Zone 级未捕获错误 → runZonedGuarded
library;

import 'dart:async';

import 'package:flutter/foundation.dart';

/// 全局错误处理器
///
/// 在 main() 中调用 [setup] 注册全局错误捕获。
/// 401 未授权时通过 [onUnauthorized] 回调跳转登录页。
class ErrorHandler {
  ErrorHandler._();

  /// 401 跳转登录的回调（由 app.dart 注入）
  static VoidCallback? onUnauthorized;

  /// 注册全局错误捕获
  static void setup() {
    // 1. Flutter 框架错误
    FlutterError.onError = (details) {
      FlutterError.presentError(details);
      _log('FlutterError', details.exceptionAsString(), details.stack);
    };

    // 2. 异步未捕获错误
    PlatformDispatcher.instance.onError = (error, stack) {
      _log('AsyncError', error.toString(), stack);
      return true; // 已处理
    };
  }

  /// 包装 runApp，捕获 Zone 级别的未处理异常
  ///
  /// 用法：在 main() 中替换 runApp(...) 为 ErrorHandler.runAppGuarded(...)
  ///
  /// 注意：回调内必须包含 WidgetsFlutterBinding.ensureInitialized() 和 runApp()，
  /// 以确保 binding 初始化与 runApp 在同一 zone 执行，避免 Zone mismatch。
  static void runAppGuarded(Future<void> Function() appMain) {
    runZonedGuarded<Future<void>>(() async {
      await appMain();
    }, (error, stack) {
      _log('ZoneError', error.toString(), stack);
    });
  }

  // ── 内部 ──

  static void _log(String tag, String message, StackTrace? stack) {
    // Debug 模式用 debugPrint（带长度限制但开发时够用）
    // Release 模式下 debugPrint 不输出，改用 print 确保可见
    final logger = kDebugMode ? debugPrint : print;
    logger('[ErrorHandler/$tag] $message');
    if (stack != null) {
      logger('[ErrorHandler/$tag] Stack:\n$stack');
    }
  }
}
