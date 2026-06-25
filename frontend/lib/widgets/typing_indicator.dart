import 'dart:math';
import 'package:flutter/material.dart';
import '../theme/colors.dart';

/// 「正在输入…」指示器 — 三个跳动圆点 + 文字
/// 设计稿：3个点依次跳动，右侧跟 "正在输入…" 文字
class TypingIndicator extends StatefulWidget {
  const TypingIndicator({super.key});

  @override
  State<TypingIndicator> createState() => _TypingIndicatorState();
}

class _TypingIndicatorState extends State<TypingIndicator>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: 16, top: 8, bottom: 4),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          ...List.generate(3, (i) {
            return ListenableBuilder(
              listenable: _controller,
              builder: (context, _) {
                final delay = i * 0.2;
                final t = (_controller.value - delay).clamp(0.0, 1.0);
                final s = 0.5 + 0.5 * sin(t * pi * 2);
                return Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 2),
                  child: Transform.scale(
                    scale: s,
                    child: Container(
                      width: 6,
                      height: 6,
                      decoration: const BoxDecoration(
                        color: YueColors.textTertiary,
                        shape: BoxShape.circle,
                      ),
                    ),
                  ),
                );
              },
            );
          }),
          const SizedBox(width: 4),
          const Text(
            '正在输入…',
            style: TextStyle(
              fontSize: 12,
              color: YueColors.textTertiary,
            ),
          ),
        ],
      ),
    );
  }
}
