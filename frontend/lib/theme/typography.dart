import 'package:flutter/material.dart';
import 'colors.dart';

/// 月下 · 字体规范
/// 字号体系：H1 / H2 / Body / Caption / Small / Button

class YueTypography {
  YueTypography._();

  static const String _fontFamily = 'PingFang SC';

  /// H1 · 页面大标题 — 启动页产品名、广场角色名
  static const TextStyle h1 = TextStyle(
    fontFamily: _fontFamily,
    fontSize: 28,
    fontWeight: FontWeight.bold,
    color: YueColors.textPrimary,
    height: 36 / 28,
  );

  /// H2 · 页面标题 — 聊天页顶部角色名、角色档案名
  static const TextStyle h2 = TextStyle(
    fontFamily: _fontFamily,
    fontSize: 20,
    fontWeight: FontWeight.w600,
    color: YueColors.textPrimary,
    height: 28 / 20,
  );

  /// Body · 正文 — 聊天气泡内容、角色背景故事
  static const TextStyle body = TextStyle(
    fontFamily: _fontFamily,
    fontSize: 16,
    fontWeight: FontWeight.normal,
    color: YueColors.textPrimary,
    height: 24 / 16,
  );

  /// Caption · 辅助文字 — 消息预览、角色简介、场景标识条
  static const TextStyle caption = TextStyle(
    fontFamily: _fontFamily,
    fontSize: 14,
    fontWeight: FontWeight.normal,
    color: YueColors.textSecondary,
    height: 20 / 14,
  );

  /// Small · 最小文字 — 时间戳、「正在输入…」、职业标签
  static const TextStyle small = TextStyle(
    fontFamily: _fontFamily,
    fontSize: 12,
    fontWeight: FontWeight.normal,
    color: YueColors.textTertiary,
    height: 16 / 12,
  );

  /// Button 文字 — 主要按钮
  static const TextStyle button = TextStyle(
    fontFamily: _fontFamily,
    fontSize: 16,
    fontWeight: FontWeight.w600,
    color: Colors.white,
    height: 24 / 16,
  );

  /// Button 次要 — 次要按钮（如「角色档案」）
  static const TextStyle buttonSecondary = TextStyle(
    fontFamily: _fontFamily,
    fontSize: 16,
    fontWeight: FontWeight.w600,
    color: YueColors.primary,
    height: 24 / 16,
  );

}

/// Material 3 TextTheme 映射（公开，供 AppTheme 使用）
TextTheme buildTextTheme() {
  return const TextTheme(
    headlineLarge: YueTypography.h1,   // H1
    headlineMedium: YueTypography.h2,  // H2
    bodyLarge: YueTypography.body,     // Body
    bodyMedium: YueTypography.caption, // Caption
    bodySmall: YueTypography.small,    // Small
  );
}
