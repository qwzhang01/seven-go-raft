/// 月下 · 统一输入框组件
///
/// 提取自多个页面的重复 TextField + InputDecoration 模式：
/// - phone_binding_page: 带前缀图标的手机号输入、验证码输入
/// - feedback_page: 多行文本输入、单行联系方式输入
/// - edit_profile_page: 居中昵称输入、多行简介输入
///
/// 使用方式：
/// ```dart
/// YueTextField(
///   hintText: '请输入手机号',
///   prefixIcon: Icons.phone_outlined,
/// )
/// ```
library;

import 'package:flutter/material.dart';
import '../theme/colors.dart';
import '../theme/spacing.dart';

/// 月下统一输入框
///
/// 统一了散落在多个页面中的 TextField 样式：
/// - fillColor: YueColors.surface
/// - borderRadius: YueRadius.md
/// - border/enabledBorder: YueColors.divider
/// - focusedBorder: YueColors.primary, width 1.5
class YueTextField extends StatelessWidget {
  final String? hintText;
  final IconData? prefixIcon;
  final TextEditingController? controller;
  final FocusNode? focusNode;
  final int maxLines;
  final int? maxLength;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final ValueChanged<String>? onChanged;
  final VoidCallback? onEditingComplete;
  final ValueChanged<String>? onSubmitted;
  final bool enabled;
  final bool obscureText;
  final bool autoFocus;
  final TextAlign textAlign;
  final double borderRadius;
  /// Accessibility: label for screen readers
  final String? semanticLabel;

  const YueTextField({
    super.key,
    this.hintText,
    this.prefixIcon,
    this.controller,
    this.focusNode,
    this.maxLines = 1,
    this.maxLength,
    this.keyboardType,
    this.textInputAction,
    this.onChanged,
    this.onEditingComplete,
    this.onSubmitted,
    this.enabled = true,
    this.obscureText = false,
    this.autoFocus = false,
    this.textAlign = TextAlign.start,
    this.borderRadius = YueRadius.md,
    this.semanticLabel,
  });

  @override
  Widget build(BuildContext context) {
    final field = TextField(
      controller: controller,
      focusNode: focusNode,
      maxLines: maxLines,
      maxLength: maxLength,
      keyboardType: keyboardType,
      textInputAction: textInputAction,
      onChanged: onChanged,
      onEditingComplete: onEditingComplete,
      onSubmitted: onSubmitted,
      enabled: enabled,
      obscureText: obscureText,
      autofocus: autoFocus,
      textAlign: textAlign,
      style: const TextStyle(
        fontSize: 16,
        color: YueColors.textPrimary,
      ),
      decoration: InputDecoration(
        hintText: hintText,
        hintStyle: const TextStyle(color: YueColors.textTertiary),
        prefixIcon: prefixIcon != null
            ? Icon(prefixIcon, color: YueColors.textSecondary, size: 20)
            : null,
        filled: true,
        fillColor: YueColors.surface,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(borderRadius),
          borderSide: const BorderSide(color: YueColors.divider),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(borderRadius),
          borderSide: const BorderSide(color: YueColors.divider),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(borderRadius),
          borderSide: const BorderSide(color: YueColors.primary, width: 1.5),
        ),
      ),
    );

    if (semanticLabel != null) {
      return Semantics(
        label: semanticLabel,
        textField: true,
        enabled: enabled,
        child: field,
      );
    }
    return field;
  }
}
