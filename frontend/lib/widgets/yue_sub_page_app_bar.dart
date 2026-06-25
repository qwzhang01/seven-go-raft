import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../theme/colors.dart';

/// 月下 · 二级页面统一 AppBar
///
/// 统一所有二级页面的返回按钮样式和背景色：
/// - backgroundColor: YueColors.background
/// - 返回按钮: Icons.chevron_left, size: 28, context.pop()
class YueSubPageAppBar extends StatelessWidget implements PreferredSizeWidget {
  /// 标题文字
  final String title;

  /// 右侧操作按钮
  final List<Widget>? actions;

  /// 是否显示返回按钮（默认 true）
  final bool showBack;

  /// 自定义 title widget（设置后 [title] 不生效）
  final Widget? titleWidget;

  /// 背景色（默认 YueColors.background）
  final Color? backgroundColor;

  const YueSubPageAppBar({
    super.key,
    required this.title,
    this.actions,
    this.showBack = true,
    this.titleWidget,
    this.backgroundColor,
  });

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);

  @override
  Widget build(BuildContext context) {
    return AppBar(
      leading: showBack
          ? IconButton(
              icon: const Icon(Icons.chevron_left, size: 28),
              onPressed: () => context.pop(),
            )
          : null,
      title: titleWidget ?? Text(title),
      backgroundColor: backgroundColor ?? YueColors.background,
      actions: actions,
    );
  }
}
