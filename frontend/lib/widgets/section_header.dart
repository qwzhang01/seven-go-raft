import 'package:flutter/material.dart';
import '../theme/colors.dart';
import '../theme/spacing.dart';
import '../theme/typography.dart';

/// 月下 · Section Header 分组标题
///
/// 两种变体：
/// - [YueSectionHeader]：左对齐小标题（通用场景）
/// - [YueDividerSectionHeader]：带左右 Divider 线的居中标题（角色档案页等）

// ── 左对齐小标题（通用） ──

class YueSectionHeader extends StatelessWidget {
  /// 标题文字
  final String title;

  /// 文字颜色（默认 YueColors.textSecondary）
  final Color? color;

  const YueSectionHeader({
    super.key,
    required this.title,
    this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
          YueSpacing.lg, YueSpacing.md, YueSpacing.lg, YueSpacing.sm),
      child: Text(title,
          style: YueTypography.caption.copyWith(
            color: color ?? YueColors.textSecondary,
            fontWeight: FontWeight.w600,
          )),
    );
  }
}

// ── 带分隔线的居中标题 ──

class YueDividerSectionHeader extends StatelessWidget {
  /// 标题文字
  final String title;

  /// 文字颜色（默认 YueColors.textSecondary）
  final Color? color;

  const YueDividerSectionHeader({
    super.key,
    required this.title,
    this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: YueSpacing.lg),
      child: Row(
        children: [
          const Expanded(child: Divider()),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: YueSpacing.md),
            child: Text(
              title,
              style: YueTypography.caption.copyWith(
                color: color ?? YueColors.textSecondary,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          const Expanded(child: Divider()),
        ],
      ),
    );
  }
}
