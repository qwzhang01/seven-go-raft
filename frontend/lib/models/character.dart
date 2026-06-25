import 'package:flutter/material.dart';
import 'memory.dart';

class Character {
  final int id;
  final String name;
  final String type;
  final int sortOrder;

  // ── UI 展示字段（MVP 硬数据，后续从后端返回）──
  final int age;
  final String occupation;
  final String oneLiner;
  final String backgroundStory;   // "关于他" — 对应后端 CharacterDetailVO.backstory
  final String backstory;          // 详情接口返回的 backstory 原始字段
  final String firstMessage;
  final String location;

  // ── 头像图片路径（本地 assets：assets/images/role/{id}.png）──
  final String avatarImagePath;

  // ── 关系与状态字段（从后端 CharacterListItemVO 返回）──
  final bool hasRelation;
  final bool hasUnread;
  final String statusText;
  final int? lastSessionId;

  // ── 记忆列表（从详情接口 CharacterDetailVO.memories 返回）──
  final List<MemoryEntry> memories;

  const Character({
    required this.id,
    required this.name,
    required this.type,
    this.sortOrder = 0,
    this.age = 0,
    this.occupation = '',
    this.oneLiner = '',
    this.backgroundStory = '',
    this.backstory = '',
    this.firstMessage = '',
    this.location = '',
    this.hasRelation = false,
    this.hasUnread = false,
    this.statusText = '',
    this.lastSessionId,
    this.memories = const [],
    String? avatarImagePath,
  }) : avatarImagePath = avatarImagePath ?? 'assets/images/role/$id.png';

  factory Character.fromJson(Map<String, dynamic> json) {
    // backstory 来自详情接口（CharacterDetailVO），backgroundStory 来自列表接口
    final backstory = json['backstory'] as String? ?? '';
    final backgroundStory = json['backgroundStory'] as String? ?? '';
    // 解析 memories 列表（详情接口返回）
    final memoriesJson = json['memories'] as List<dynamic>?;
    final memories = memoriesJson != null
        ? memoriesJson
            .map((e) => MemoryEntry.fromJson(e as Map<String, dynamic>))
            .toList()
        : <MemoryEntry>[];
    final id = json['id'] as int;
    return Character(
      id: id,
      name: json['name'] as String,
      type: json['type'] as String? ?? '',
      sortOrder: json['sortOrder'] as int? ?? 0,
      age: json['age'] as int? ?? 0,
      occupation: json['occupation'] as String? ?? '',
      oneLiner: json['oneLiner'] as String? ?? '',
      backstory: backstory,
      backgroundStory: backstory.isNotEmpty ? backstory : backgroundStory,
      firstMessage: json['firstMessage'] as String? ?? '',
      location: json['location'] as String? ?? '',
      hasRelation: json['hasRelation'] as bool? ?? false,
      hasUnread: json['hasUnread'] as bool? ?? false,
      statusText: json['statusText'] as String? ?? '',
      lastSessionId: json['lastSessionId'] as int?,
      memories: memories,
      avatarImagePath: json['avatarImagePath'] as String?,
    );
  }

  IconData get icon {
    return switch (type) {
      'BARISTA' => Icons.coffee_outlined,
      'MUSICIAN' => Icons.music_note_outlined,
      'REGULAR' => Icons.computer_outlined,
      'WRITER' => Icons.menu_book_outlined,
      _ => Icons.person_outline,
    };
  }

  String get avatarColor {
    return switch (type) {
      'BARISTA' => '0xFF6B4E3D',
      'MUSICIAN' => '0xFF5A6A7A',
      'REGULAR' => '0xFF4A5A6E',
      'WRITER' => '0xFF7A8A9A',
      _ => '0xFF8B7E74',
    };
  }
}