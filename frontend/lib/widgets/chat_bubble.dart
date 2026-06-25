import 'character_avatar.dart';
import 'package:flutter/material.dart';
import '../models/chat_message.dart';
import '../theme/colors.dart';
import '../theme/spacing.dart';

/// 聊天气泡 — AI（左对齐白色）和用户（右对齐暖灰）
/// 增强版：支持角色头像、消息状态指示
class ChatBubble extends StatelessWidget {
  final String content;
  final bool isUser;
  final String? timeText;
  final VoidCallback? onLongPress;
  final IconData? avatarIcon;
  final Color? avatarColor;
  final String? avatarImagePath;
  final MessageStatus? status;

  const ChatBubble({
    super.key,
    required this.content,
    required this.isUser,
    this.timeText,
    this.onLongPress,
    this.avatarIcon,
    this.avatarColor,
    this.avatarImagePath,
    this.status,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: YueSpacing.lg,
        vertical: YueSpacing.xs,
      ),
      child: Row(
        mainAxisAlignment: isUser ? MainAxisAlignment.end : MainAxisAlignment.start,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // AI 头像（左侧）
          if (!isUser && avatarIcon != null) ...[
            CharacterAvatar(
              icon: avatarIcon!,
              avatarColor: avatarColor ?? YueColors.surfaceWarm,
              size: CharacterAvatarSize.sm,
              imagePath: avatarImagePath,
            ),
            const SizedBox(width: YueSpacing.xs),
          ] else if (!isUser) ...[
            const SizedBox(width: 40), // 预留头像位置（无头像时）
          ],

          // 气泡内容
          Flexible(
            child: GestureDetector(
              onLongPress: onLongPress,
              child: Column(
                crossAxisAlignment: isUser ? CrossAxisAlignment.end : CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    constraints: BoxConstraints(
                      maxWidth: MediaQuery.of(context).size.width * 0.70,
                    ),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      color: isUser ? YueColors.bubbleSelf : YueColors.bubbleAi,
                      borderRadius: BorderRadius.only(
                        topLeft: const Radius.circular(16),
                        topRight: const Radius.circular(16),
                        bottomLeft: Radius.circular(isUser ? 16 : 4),
                        bottomRight: Radius.circular(isUser ? 4 : 16),
                      ),
                      border: isUser
                          ? null
                          : Border.all(color: YueColors.divider, width: 0.5),
                      boxShadow: isUser
                          ? null
                          : [
                              BoxShadow(
                                color: YueColors.mask.withValues(alpha: 0.04),
                                blurRadius: 8,
                                offset: const Offset(0, 2),
                              ),
                            ],
                    ),
                    child: Text(
                      content,
                      style: const TextStyle(
                        fontSize: 16,
                        color: YueColors.textPrimary,
                        height: 1.6,
                      ),
                    ),
                  ),
                  // 消息状态指示（仅用户消息）
                  if (isUser && status != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 4, right: 4),
                      child: _MessageStatusIcon(status: status!),
                    ),
                ],
              ),
            ),
          ),

          // 用户侧留白
          if (isUser) const SizedBox(width: 40),
        ],
      ),
    );
  }
}

/// 消息状态图标
class _MessageStatusIcon extends StatelessWidget {
  final MessageStatus status;

  const _MessageStatusIcon({required this.status});

  @override
  Widget build(BuildContext context) {
    switch (status) {
      case MessageStatus.sending:
        return const SizedBox(
          width: 12,
          height: 12,
          child: CircularProgressIndicator(
            strokeWidth: 1.5,
            color: YueColors.textTertiary,
          ),
        );
      case MessageStatus.sent:
        return const Icon(
          Icons.check,
          size: 14,
          color: YueColors.textTertiary,
        );
      case MessageStatus.read:
        return const Icon(
          Icons.done_all,
          size: 14,
          color: YueColors.accent,
        );
      case MessageStatus.failed:
        return const Icon(
          Icons.error_outline,
          size: 14,
          color: YueColors.danger,
        );
    }
  }
}

/// 时间戳分隔线（增强版 — 居中、带日期气泡）
class TimeStampDivider extends StatelessWidget {
  final String timeText;

  const TimeStampDivider({super.key, required this.timeText});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: YueSpacing.md),
      child: Center(
        child: Container(
          padding: const EdgeInsets.symmetric(
            horizontal: YueSpacing.md,
            vertical: YueSpacing.xs,
          ),
          decoration: BoxDecoration(
            color: YueColors.surfaceWarm,
            borderRadius: BorderRadius.circular(YueRadius.sm),
          ),
          child: Text(
            timeText,
            style: const TextStyle(
              fontSize: 12,
              color: YueColors.textTertiary,
            ),
          ),
        ),
      ),
    );
  }
}
