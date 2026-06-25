/// 用户与角色的关系状态
enum RelationStatus {
  browsing,    // 遇见（在场景中看到角色）
  chatting,    // 聊天中（可以聊，没有关系）
  established, // 已建立关系（专属称呼、记忆、主动联系）
  developing,  // 关系发展中（Phase 2）
}

/// 用户与角色的关系模型 — 对应后端 GET /relations 和 GET /relations/:characterId 出参
class Relation {
  final int id;
  final int characterId;
  final String characterName;
  final String characterType;
  final String characterAvatarColor;
  final String characterOccupation;
  final String status; // established / developing
  final String? customNickname;
  final int intimacyLevel;
  final String? lastMessage;
  final String? lastMessageAt;
  final DateTime? establishedAt;
  final int? sessionCount;
  final int? totalMessages;

  const Relation({
    required this.id,
    required this.characterId,
    required this.characterName,
    required this.characterType,
    this.characterAvatarColor = '',
    this.characterOccupation = '',
    this.status = 'established',
    this.customNickname,
    this.intimacyLevel = 0,
    this.lastMessage,
    this.lastMessageAt,
    this.establishedAt,
    this.sessionCount,
    this.totalMessages,
  });

  factory Relation.fromJson(Map<String, dynamic> json) {
    return Relation(
      id: json['id'] as int,
      characterId: json['characterId'] as int,
      characterName: json['characterName'] as String? ?? '',
      characterType: json['characterType'] as String? ?? '',
      characterAvatarColor: json['characterAvatarColor'] as String? ?? '',
      characterOccupation: json['characterOccupation'] as String? ?? '',
      status: json['status'] as String? ?? 'established',
      customNickname: json['customNickname'] as String?,
      intimacyLevel: json['intimacyLevel'] as int? ?? 0,
      lastMessage: json['lastMessage'] as String?,
      lastMessageAt: json['lastMessageAt'] as String?,
      establishedAt: json['establishedAt'] != null
          ? DateTime.tryParse(json['establishedAt'] as String)
          : null,
      sessionCount: json['sessionCount'] as int?,
      totalMessages: json['totalMessages'] as int?,
    );
  }
}
