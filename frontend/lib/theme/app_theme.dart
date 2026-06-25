/// 月下 · Material 3 主题
/// 仅 Light Theme（月下无 Dark Mode）
library;

import 'package:flutter/material.dart';
import 'colors.dart';
import 'spacing.dart';
import 'typography.dart';

class AppTheme {
  AppTheme._();

  static ThemeData get light {
    final colorScheme = ColorScheme.light(
      primary: YueColors.primary,
      onPrimary: Colors.white,
      primaryContainer: YueColors.primaryLight,
      secondary: YueColors.accent,
      onSecondary: Colors.white,
      surface: YueColors.surface,
      onSurface: YueColors.textPrimary,
      surfaceContainerLowest: YueColors.background,
      error: YueColors.danger,
      outline: YueColors.divider,
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: YueColors.background,

      // 字体 — 强制统一，避免 iOS 用 SF / Android 用 Roboto 的差异
      fontFamily: 'Roboto',

      // 字体主题
      textTheme: buildTextTheme(),

      // 锁定平台渲染风格 — 统一 Material 风格
      platform: TargetPlatform.android,

      // AppBar
      appBarTheme: const AppBarTheme(
        backgroundColor: YueColors.background,
        foregroundColor: YueColors.textPrimary,
        elevation: 0,
        centerTitle: false,
        titleTextStyle: YueTypography.h2,
      ),

      // 底部导航
      bottomNavigationBarTheme: const BottomNavigationBarThemeData(
        backgroundColor: YueColors.surface,
        selectedItemColor: YueColors.primary,
        unselectedItemColor: YueColors.textTertiary,
        type: BottomNavigationBarType.fixed,
        elevation: 0,
        selectedLabelStyle: YueTypography.small,
        unselectedLabelStyle: YueTypography.small,
      ),

      // 卡片
      cardTheme: const CardThemeData(
        color: YueColors.surface,
        elevation: 2,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(YueRadius.md)),
        ),
      ),

      // 输入框
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: YueColors.surface,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: YueSpacing.lg,
          vertical: YueSpacing.md,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(YueRadius.sm),
          borderSide: const BorderSide(color: YueColors.divider),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(YueRadius.sm),
          borderSide: const BorderSide(color: YueColors.divider),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(YueRadius.sm),
          borderSide: const BorderSide(color: YueColors.primary, width: 1.5),
        ),
        hintStyle: const TextStyle(color: YueColors.textTertiary),
      ),

      // 按钮
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: YueColors.primary,
          foregroundColor: const Color(0xFFF5F0E8),
          minimumSize: const Size(double.infinity, 48),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(24),
          ),
          textStyle: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w600,
            color: Color(0xFFF5F0E8),
          ),
          elevation: 2,
          shadowColor: YueColors.primary.withValues(alpha: 0.25),
        ),
      ),

      // 分割线
      dividerTheme: const DividerThemeData(
        color: YueColors.divider,
        thickness: 1,
        space: 0,
      ),
    );
  }
}
