/// 月下 · 统一卡片容器
///
/// 提取自多个页面的重复 Container + BoxDecoration 模式：
/// - Container(color: YueColors.surface)
/// - borderRadius: YueRadius.md
/// - border: Border.all(color: YueColors.divider)
///
/// 使用方式：
/// ```dart
/// YueCard(
///   child: Column(...),
/// )
/// ```
library;

import 'package:flutter/material.dart';
import '../theme/colors.dart';
import '../theme/spacing.dart';

/// 月下统一卡片容器
///
/// 统一了散落在多个页面中的卡片样式：
/// - 背景色：YueColors.surface
/// - 圆角：YueRadius.md
/// - 边框：YueColors.divider
/// - 可选阴影
class YueCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry? padding;
  final EdgeInsetsGeometry? margin;
  final double borderRadius;
  final bool showBorder;
  final bool showShadow;
  final Color? color;

  const YueCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(YueSpacing.lg),
    this.margin,
    this.borderRadius = YueRadius.md,
    this.showBorder = true,
    this.showShadow = false,
    this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: padding,
      margin: margin,
      decoration: BoxDecoration(
        color: color ?? YueColors.surface,
        borderRadius: BorderRadius.circular(borderRadius),
        border: showBorder
            ? Border.all(color: YueColors.divider)
            : null,
        boxShadow: showShadow
            ? [
                BoxShadow(
                  color: YueColors.mask.withValues(alpha: 0.04),
                  blurRadius: 8,
                  offset: const Offset(0, 2),
                ),
              ]
            : null,
      ),
      child: child,
    );
  }
}
