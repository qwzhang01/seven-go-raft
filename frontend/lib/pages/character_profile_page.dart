import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../models/character.dart';
import '../models/memory.dart';
import '../models/relation.dart';
import '../providers/character_provider.dart';
import '../providers/relation_provider.dart';
import '../theme/colors.dart';
import '../theme/spacing.dart';
import '../theme/typography.dart';
import '../widgets/yue_sub_page_app_bar.dart';
import '../widgets/yue_primary_button.dart';

/// 月下 · 角色档案页
/// 角色详情 + 背景故事 + 他对你的了解
class CharacterProfilePage extends StatefulWidget {
  final String characterId;

  const CharacterProfilePage({super.key, required this.characterId});

  @override
  State<CharacterProfilePage> createState() => _CharacterProfilePageState();
}

class _CharacterProfilePageState extends State<CharacterProfilePage> {
  Character _character = const Character(id: 0, name: '', type: '');
  bool _hasRelation = false;
  List<MemoryEntry> _memories = [];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final characterProvider = context.read<CharacterProvider>();

      // 确保角色列表已加载（列表接口不含 backstory/memories）
      if (characterProvider.characters.isEmpty) {
        await characterProvider.fetchCharacters();
      }

      // 先用列表数据渲染基础信息
      final listCharacter = characterProvider.getCharacterById(int.parse(widget.characterId));
      if (listCharacter != null && mounted) {
        setState(() => _character = listCharacter);
      }

      // 调用详情接口获取完整数据（backstory + memories）
      await characterProvider.fetchDetail(int.parse(widget.characterId));
      final detail = characterProvider.getCharacterById(int.parse(widget.characterId));
      if (detail != null && mounted) {
        setState(() {
          _character = detail;
          // 直接从详情接口的 memories 字段获取记忆数据
          _memories = detail.memories;
        });
      }

      // 从 RelationProvider 检查关系状态
      final relationProvider = context.read<RelationProvider>();
      await relationProvider.fetchRelations();
      final relation = relationProvider.relations.firstWhere(
        (r) => r.characterId.toString() == widget.characterId,
        orElse: () => Relation(
          id: -1,
          characterId: -1,
          characterName: '',
          characterType: '',
          customNickname: '',
          establishedAt: DateTime.now(),
        ),
      );

      if (relation.characterId != -1 && mounted) {
        setState(() => _hasRelation = true);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: YueSubPageAppBar(title: '${_character.name} · 角色档案'),
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: YueSpacing.lg),
        child: Column(
          children: [
            const SizedBox(height: YueSpacing.md),

            // ── 角色头像卡片 ──
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(
                vertical: 32,
                horizontal: 20,
              ),
              decoration: BoxDecoration(
                color: YueColors.surface,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Column(
                children: [
                  // 圆形头像
                  Container(
                    width: 100,
                    height: 100,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      image: DecorationImage(
                        image: AssetImage(_character.avatarImagePath),
                        fit: BoxFit.cover,
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),

                  // 名字
                  Text(
                    _character.name,
                    style: YueTypography.h1,
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 4),

                  // 地点 · 职业 · 年龄
                  Text(
                    '${_character.location} · ${_character.occupation} · ${_character.age}岁',
                    style: YueTypography.body.copyWith(
                      color: YueColors.textSecondary,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 8),

                  // 关系标签
                  if (_hasRelation)
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
                      decoration: BoxDecoration(
                        color: YueColors.accent,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Text(
                        '♥ 已建立关系',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                ],
              ),
            ),

            const SizedBox(height: 12),

            // ── 关于他 ──
            _SectionCard(
              title: '关于他',
              child: Text(
                _character.backgroundStory.isNotEmpty
                    ? _character.backgroundStory
                    : '暂无信息',
                style: YueTypography.body.copyWith(
                  height: 1.8,
                  color: _character.backgroundStory.isNotEmpty
                      ? null
                      : YueColors.textSecondary,
                ),
              ),
            ),

            // ── 他对你的了解 ──（始终显示，无记忆时提示空状态）
            const SizedBox(height: 12),
            _SectionCard(
              title: '他对你的了解',
              child: _memories.isNotEmpty
                  ? Column(
                      children: _memories.map((m) => _MemoryItem(memory: m)).toList(),
                    )
                  : Text(
                      '开始聊天后，他会记住关于你的事',
                      style: YueTypography.body.copyWith(
                        color: YueColors.textSecondary,
                      ),
                    ),
            ),

            const SizedBox(height: YueSpacing.xl),

            // 继续聊天按钮
            YuePrimaryButton(
              text: '继续聊天',
              onPressed: () => context.push('/home/chat/${_character.id}'),
              icon: const Icon(Icons.chat_bubble_outline, size: 18),
            ),

            const SizedBox(height: YueSpacing.xxxl),
          ],
        ),
      ),
    );
  }

}

// ── Section Card 白色分组卡片 ──

class _SectionCard extends StatelessWidget {
  final String title;
  final Widget child;

  const _SectionCard({required this.title, required this.child});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: YueColors.surface,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: YueTypography.caption.copyWith(
              color: YueColors.textSecondary,
              fontWeight: FontWeight.w600,
              letterSpacing: 1,
            ),
          ),
          const SizedBox(height: 12),
          child,
        ],
      ),
    );
  }
}

// ── 记忆条目 ──

class _MemoryItem extends StatelessWidget {
  final MemoryEntry memory;

  const _MemoryItem({required this.memory});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('💡', style: TextStyle(fontSize: 14)),
          const SizedBox(width: 8),
          Expanded(
            child: Text(memory.content, style: YueTypography.body),
          ),
        ],
      ),
    );
  }
}
