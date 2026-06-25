import 'package:flutter/material.dart';
import '../theme/colors.dart';
import '../theme/spacing.dart';

/// 场景标识条 — 聊天页顶部
/// 设计稿：左边 3px accent 竖线，暖色背景，可展开
class SceneIndicator extends StatefulWidget {
  final String sceneName;
  final String atmosphere;
  final bool hasRelation;

  const SceneIndicator({
    super.key,
    required this.sceneName,
    required this.atmosphere,
    this.hasRelation = false,
  });

  @override
  State<SceneIndicator> createState() => _SceneIndicatorState();
}

class _SceneIndicatorState extends State<SceneIndicator> {
  bool _expanded = false;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => setState(() => _expanded = !_expanded),
      child: Container(
        width: double.infinity,
        margin: const EdgeInsets.symmetric(
          horizontal: YueSpacing.lg,
          vertical: YueSpacing.sm,
        ),
        padding: const EdgeInsets.fromLTRB(
          YueSpacing.md, YueSpacing.sm, YueSpacing.md, YueSpacing.sm,
        ),
        decoration: BoxDecoration(
          color: YueColors.surfaceWarm,
          borderRadius: BorderRadius.circular(YueRadius.sm),
          border: const Border(
            left: BorderSide(
              color: YueColors.accent,
              width: 3,
            ),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    widget.sceneName,
                    style: const TextStyle(
                      fontSize: 12,
                      color: YueColors.textSecondary,
                      height: 1.6,
                    ),
                  ),
                ),
                if (widget.hasRelation) ...[
                  const SizedBox(width: YueSpacing.xs),
                  const Icon(
                    Icons.favorite,
                    color: YueColors.accent,
                    size: 14,
                  ),
                ],
              ],
            ),
            if (_expanded) ...[
              const SizedBox(height: YueSpacing.xs),
              Text(
                widget.atmosphere,
                style: const TextStyle(
                  fontSize: 12,
                  color: YueColors.textSecondary,
                  height: 1.6,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
