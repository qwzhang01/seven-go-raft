import 'package:flutter/material.dart';
import '../theme/colors.dart';
import '../theme/spacing.dart';

/// 动作描述 — AI 回复中的动作行
/// 设计稿：左对齐（与 AI 气泡左对齐），无气泡，斜体，暮色蓝灰
/// 增强版：左侧加一条细竖线装饰，强化"动作叙述"的视觉层级
class ActionDescription extends StatelessWidget {
  final String text;

  const ActionDescription({super.key, required this.text});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(
        left: YueSpacing.lg + 16, // 与 AI 气泡左对齐（预留头像位 + 内缩）
        right: YueSpacing.lg,
        top: YueSpacing.xs,
        bottom: YueSpacing.xs,
      ),
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // 左侧竖线装饰
            Container(
              width: 2,
              margin: const EdgeInsets.only(right: YueSpacing.sm),
              decoration: BoxDecoration(
                color: YueColors.actionText.withValues(alpha: 0.3),
                borderRadius: BorderRadius.circular(1),
              ),
            ),
            // 内容
            Expanded(
              child: Text(
                text,
                style: const TextStyle(
                  fontSize: 14,
                  fontStyle: FontStyle.italic,
                  color: YueColors.actionText,
                  height: 1.6,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
