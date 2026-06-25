/// 月下 · 统一主按钮
///
/// 提取自多个页面的重复全宽圆角 ElevatedButton 模式：
/// - subscription_page: height 52, borderRadius 26, primary accent
/// - phone_binding_page: height 52, borderRadius 26, primary accent
/// - feedback_page: height 48
/// - relation_card: height 44, borderRadius 24 (smaller variant)
///
/// 使用方式：
/// ```dart
/// YuePrimaryButton(
///   text: '立即订阅',
///   onPressed: () => ...,
/// )
/// ```
library;

import 'package:flutter/material.dart';
import '../theme/colors.dart';

/// 月下统一主按钮
///
/// 全宽、圆角、强调色的主操作按钮。
/// 默认高度 52，圆角 26，背景 YueColors.accent。
class YuePrimaryButton extends StatelessWidget {
  final String text;
  final VoidCallback? onPressed;
  final double height;
  final double borderRadius;
  final bool isLoading;
  final Widget? icon;
  final Color? backgroundColor;
  /// Accessibility: tooltip for screen readers
  final String? tooltip;

  const YuePrimaryButton({
    super.key,
    required this.text,
    this.onPressed,
    this.height = 52,
    this.borderRadius = 26,
    this.isLoading = false,
    this.icon,
    this.backgroundColor,
    this.tooltip,
  });

  @override
  Widget build(BuildContext context) {
    final bgColor = backgroundColor ?? YueColors.accent;
    final semanticLabel = tooltip ?? text;
    return Semantics(
      button: true,
      enabled: !isLoading && onPressed != null,
      label: isLoading ? '$semanticLabel (加载中)' : semanticLabel,
      child: SizedBox(
        width: double.infinity,
        height: height,
        child: ElevatedButton(
          onPressed: isLoading ? null : onPressed,
        style: ElevatedButton.styleFrom(
          backgroundColor: bgColor,
          foregroundColor: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(borderRadius),
          ),
          elevation: 2,
          shadowColor: bgColor.withValues(alpha: 0.25),
        ),
        child: isLoading
            ? SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: Colors.white,
                ),
              )
            : Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  if (icon != null) ...[
                    icon!,
                    const SizedBox(width: 8),
                  ],
                  Text(
                    text,
                    style: TextStyle(
                      fontSize: height > 46 ? 17 : 16,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
        ),
      ),
    );
  }
}

/// 小尺寸主按钮变体（高度 44，圆角 24）
class YuePrimaryButtonSmall extends StatelessWidget {
  final String text;
  final VoidCallback? onPressed;
  final bool isLoading;
  final Widget? icon;

  const YuePrimaryButtonSmall({
    super.key,
    required this.text,
    this.onPressed,
    this.isLoading = false,
    this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return YuePrimaryButton(
      text: text,
      onPressed: onPressed,
      height: 44,
      borderRadius: 24,
      isLoading: isLoading,
      icon: icon,
    );
  }
}
