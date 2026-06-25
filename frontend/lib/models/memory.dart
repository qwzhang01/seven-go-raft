/// 角色对用户的记忆条目模型
library;

/// 角色对用户的记忆条目 — 对应后端 GET /memories/:characterId 出参
class MemoryEntry {
  final String id;
  final String content;
  final String category; // 称呼/习惯/事件/人物
  final int importance;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  const MemoryEntry({
    required this.id,
    required this.content,
    required this.category,
    this.importance = 0,
    this.createdAt,
    this.updatedAt,
  });

  factory MemoryEntry.fromJson(Map<String, dynamic> json) {
    return MemoryEntry(
      id: json['id'].toString(),
      content: json['content'] as String,
      category: json['category'] as String,
      importance: json['importance'] as int? ?? 0,
      createdAt: json['createdAt'] != null
          ? DateTime.tryParse(json['createdAt'] as String)
          : null,
      updatedAt: json['updatedAt'] != null
          ? DateTime.tryParse(json['updatedAt'] as String)
          : null,
    );
  }
}
