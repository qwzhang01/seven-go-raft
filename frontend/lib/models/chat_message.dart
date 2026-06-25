/// 消息角色枚举
enum MessageRole { user, assistant }

/// 消息状态枚举 — 发送中 / 已发送 / 已读 / 发送失败
enum MessageStatus { sending, sent, read, failed }

class ChatMessage {
  final String id;
  final String sessionId;
  final MessageRole role;
  final String content;
  final DateTime? timestamp;
  final bool isAction;
  final bool isRegenerated;
  final MessageStatus? status;
  final String? errorMessage;

  const ChatMessage({
    required this.id,
    required this.sessionId,
    required this.role,
    required this.content,
    this.timestamp,
    this.isAction = false,
    this.isRegenerated = false,
    this.status,
    this.errorMessage,
  });

  factory ChatMessage.fromJson(Map<String, dynamic> json) {
    return ChatMessage(
      id: json['id'].toString(),
      sessionId: json['sessionId'].toString(),
      role: json['role'] == 'USER' ? MessageRole.user : MessageRole.assistant,
      content: json['content'] as String,
      timestamp: json['timestamp'] != null
          ? DateTime.tryParse(json['timestamp'] as String)
          : null,
      isAction: json['isAction'] as bool? ?? false,
      isRegenerated: json['isRegenerated'] as bool? ?? false,
      status: json['status'] != null
          ? MessageStatus.values.firstWhere(
              (e) => e.name == json['status'],
              orElse: () => MessageStatus.sent,
            )
          : null,
      errorMessage: json['errorMessage'] as String?,
    );
  }

  bool get isUser => role == MessageRole.user;

  /// 判断是否应该显示时间分隔线（与前一条消息间隔 > 5 分钟）
  bool shouldShowTimestamp(DateTime? previousTime) {
    if (previousTime == null || timestamp == null) return true;
    return timestamp!.difference(previousTime).inMinutes >= 5;
  }
}
