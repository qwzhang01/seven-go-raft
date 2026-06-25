class ChatSession {
  final int id;
  final int userId;
  final int characterId;
  final String? summary;
  final String? lastMessageAt;

  // ── UI 展示字段（演示用，实际从 Character 关联获取）──
  final String characterName;
  final String characterEmoji;
  final String characterOccupation;
  final bool hasRelation;
  final int unreadCount;
  final String? lastMessage;

  const ChatSession({
    required this.id,
    required this.userId,
    required this.characterId,
    this.summary,
    this.lastMessageAt,
    this.characterName = '',
    this.characterEmoji = 'person',
    this.characterOccupation = '',
    this.hasRelation = false,
    this.unreadCount = 0,
    this.lastMessage,
  });

  factory ChatSession.fromJson(Map<String, dynamic> json) {
    return ChatSession(
      id: (json['id'] as num?)?.toInt() ?? 0,
      userId: (json['userId'] as num?)?.toInt() ?? 0,
      characterId: (json['characterId'] as num?)?.toInt() ?? 0,
      summary: json['summary'] as String?,
      lastMessageAt: json['lastMessageAt'] as String?,
      characterName: json['characterName'] as String? ?? '',
      characterEmoji: (json['characterEmoji'] ?? json['characterType']) as String? ?? 'person',
      characterOccupation: json['characterOccupation'] as String? ?? '',
      hasRelation: json['hasRelation'] as bool? ?? false,
      unreadCount: (json['unreadCount'] as num?)?.toInt() ?? 0,
      lastMessage: json['lastMessage'] as String?,
    );
  }
}
