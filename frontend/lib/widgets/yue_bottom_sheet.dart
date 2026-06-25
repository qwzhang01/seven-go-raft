/// 月下 · 底部弹窗组件
///
/// 提取自多个页面的重复 BottomSheet 模式：
/// - chat_page: 消息菜单 bottom sheet（拖拽条 + 列表）
/// - subscription_page: 确认订阅 bottom sheet（拖拽条 + 内容）
/// - edit_profile_page: 性别选择 bottom sheet
/// - plaza_page: (未直接使用但可能需要）
///
/// 拖拽条样式：width 32, height 4, color YueColors.divider, borderRadius 2
library;

import 'package:flutter/material.dart';
import '../theme/colors.dart';
import '../theme/spacing.dart';

/// 月下底部弹窗拖拽条
///
/// 统一宽度 32、高度 4、颜色 YueColors.divider、圆角 2
class _YueBottomSheetHandle extends StatelessWidget {
  const _YueBottomSheetHandle();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 32,
      height: 4,
      decoration: BoxDecoration(
        color: YueColors.divider,
        borderRadius: BorderRadius.circular(2),
      ),
    );
  }
}

/// 显示月下风格底部弹窗
///
/// 统一了背景色、圆角、拖拽条、顶部间距等样式。
///
/// [builder] 为弹窗内容构建器，无需再添加拖拽条（自动添加）。
Future<T?> showYueBottomSheet<T>({
  required BuildContext context,
  required WidgetBuilder builder,
  bool isScrollControlled = false,
}) {
  return showModalBottomSheet<T>(
    context: context,
    backgroundColor: YueColors.surface,
    isScrollControlled: isScrollControlled,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(
        top: Radius.circular(YueRadius.lg),
      ),
    ),
    builder: (_) => Padding(
      padding: const EdgeInsets.only(
        top: YueSpacing.sm,
        left: YueSpacing.xl,
        right: YueSpacing.xl,
        bottom: YueSpacing.lg,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // 自动添加拖拽条
          const Align(
            alignment: Alignment.topCenter,
            child: _YueBottomSheetHandle(),
          ),
          const SizedBox(height: YueSpacing.lg),
          // 用户内容
          builder(_),
        ],
      ),
    ),
  );
}
