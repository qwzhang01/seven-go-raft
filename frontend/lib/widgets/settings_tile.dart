import 'package:flutter/material.dart';
import '../theme/colors.dart';
import '../theme/spacing.dart';
import '../theme/typography.dart';

/// 月下 · Settings Tile 系列组件
///
/// 统一所有设置列表项的样式，支持：
/// - Switch 类型（[YueSwitchTile]）
/// - Navigation 类型（[YueNavigationTile]）
/// - 通用类型（[YueSettingsTile]）

// ── Switch 类型 ──

class YueSwitchTile extends StatelessWidget {
  /// 左侧图标
  final IconData icon;

  /// 标题
  final String title;

  /// 副标题
  final String? subtitle;

  /// Switch 当前值
  final bool value;

  /// Switch 变化回调
  final ValueChanged<bool>? onChanged;

  /// 是否启用（默认 true）
  final bool enabled;

  const YueSwitchTile({
    super.key,
    required this.icon,
    required this.title,
    this.subtitle,
    required this.value,
    this.onChanged,
    this.enabled = true,
  });

  @override
  Widget build(BuildContext context) {
    final effectiveOnChanged = enabled ? onChanged : null;
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: YueSpacing.lg),
      leading: Icon(icon,
          color: enabled ? YueColors.textSecondary : YueColors.textTertiary,
          size: 22),
      title: Text(title,
          style: TextStyle(
            fontSize: 16,
            color: enabled ? YueColors.textPrimary : YueColors.textTertiary,
          )),
      subtitle: subtitle != null
          ? Text(subtitle!,
              style: YueTypography.small.copyWith(
                color: enabled ? YueColors.textTertiary : YueColors.mask,
                height: 1.4,
              ))
          : null,
      trailing: Switch(
        value: value,
        onChanged: effectiveOnChanged,
        activeThumbColor: YueColors.accent,
      ),
    );
  }
}

// ── Navigation 类型 ──

class YueNavigationTile extends StatelessWidget {
  /// 左侧图标
  final IconData icon;

  /// 标题
  final String title;

  /// 副标题
  final String? subtitle;

  /// 右侧值文字（如"未绑定"、"已设置"）
  final String? value;

  /// 是否为危险操作样式（红色文字）
  final bool isDestructive;

  /// 是否启用（默认 true）
  final bool enabled;

  /// 点击回调
  final VoidCallback? onTap;

  const YueNavigationTile({
    super.key,
    required this.icon,
    required this.title,
    this.subtitle,
    this.value,
    this.isDestructive = false,
    this.enabled = true,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final titleColor = !enabled
        ? YueColors.textTertiary
        : isDestructive
            ? YueColors.danger
            : YueColors.textPrimary;
    final iconColor = !enabled
        ? YueColors.textTertiary
        : isDestructive
            ? YueColors.danger
            : YueColors.textSecondary;

    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: YueSpacing.lg),
      leading: Icon(icon, color: iconColor, size: 22),
      title: Text(title, style: TextStyle(fontSize: 16, color: titleColor)),
      subtitle: subtitle != null
          ? Text(subtitle!,
              style: YueTypography.small.copyWith(
                color: enabled ? YueColors.textTertiary : YueColors.mask,
                height: 1.4,
              ))
          : null,
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (value != null)
            Text(value!,
                style: YueTypography.small.copyWith(
                  color: enabled ? YueColors.textTertiary : YueColors.mask,
                )),
          if (value != null) const SizedBox(width: YueSpacing.xs),
          Icon(Icons.chevron_right,
              color: enabled ? YueColors.textTertiary : YueColors.mask,
              size: 20),
        ],
      ),
      onTap: enabled ? onTap : null,
    );
  }
}

// ── 通用类型（简单图标 + 标题 + 右侧） ──

class YueSettingsTile extends StatelessWidget {
  /// 左侧图标
  final IconData icon;

  /// 图标颜色（默认 YueColors.textSecondary）
  final Color? iconColor;

  /// 标题
  final String title;

  /// 标题颜色（默认 YueColors.textPrimary）
  final Color? titleColor;

  /// 右侧自定义 widget
  final Widget? trailing;

  /// 点击回调
  final VoidCallback? onTap;

  const YueSettingsTile({
    super.key,
    required this.icon,
    this.iconColor,
    required this.title,
    this.titleColor,
    this.trailing,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: YueSpacing.lg),
      leading: Icon(icon, color: iconColor ?? YueColors.textSecondary, size: 22),
      title: Text(title,
          style: TextStyle(
            fontSize: 16,
            color: titleColor ?? YueColors.textPrimary,
          )),
      trailing: trailing ??
          const Icon(Icons.chevron_right,
              color: YueColors.textTertiary, size: 20),
      onTap: onTap,
    );
  }
}
