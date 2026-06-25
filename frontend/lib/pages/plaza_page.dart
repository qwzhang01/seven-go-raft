import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../models/character.dart';
import '../providers/character_provider.dart';
import '../theme/colors.dart';
import '../theme/spacing.dart';
import '../theme/typography.dart';

import '../widgets/yue_primary_button.dart';

/// 月下 · 广场页 — 纵向角色卡片堆叠
/// 与设计稿 app-preview.html 严格对齐
class PlazaPage extends StatefulWidget {
  const PlazaPage({super.key});

  @override
  State<PlazaPage> createState() => _PlazaPageState();
}

class _PlazaPageState extends State<PlazaPage> {
  @override
  void initState() {
    super.initState();
    // Fetch characters on first load
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<CharacterProvider>().fetchCharacters();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<CharacterProvider>(
      builder: (context, characterProvider, _) {
        final characters = characterProvider.characters;

        return Scaffold(
      appBar: AppBar(
        title: const Text('广场'),
        actions: [
          // 检查是否有已建立关系的角色
          Consumer<CharacterProvider>(
            builder: (_, cp, __) {
              final hasAnyRelation = cp.characters.any((c) => c.hasRelation);
              if (hasAnyRelation) {
                return Padding(
                  padding: const EdgeInsets.only(right: 16),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
                    decoration: BoxDecoration(
                      color: YueColors.accent,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.favorite, color: Colors.white, size: 12),
                        SizedBox(width: 3),
                        Text(
                          '已建立关系',
                          style: TextStyle(fontSize: 11, color: Colors.white),
                        ),
                      ],
                    ),
                  ),
                );
              }
              return const SizedBox.shrink();
            },
          ),
        ],
      ),
      body: characterProvider.isLoading && characters.isEmpty
          ? const Center(child: CircularProgressIndicator())
          : Column(
        children: [
          // 卡片堆叠区域
          Expanded(
            child: CustomScrollView(
              slivers: [
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(
                    YueSpacing.lg, YueSpacing.lg, YueSpacing.lg, 0,
                  ),
                  sliver: SliverList(
                    delegate: SliverChildBuilderDelegate(
                      (_, i) => Padding(
                        padding: EdgeInsets.only(
                          bottom: i < characters.length - 1 ? 24 : 0,
                        ),
                        child: _CharacterCard(character: characters[i]),
                      ),
                      childCount: characters.length,
                    ),
                  ),
                ),

              ],
            ),
          ),
        ],
      ),
        );
      },
    );
  }


}

// ── 主角色卡片 ──

class _CharacterCard extends StatelessWidget {
  final Character character;

  const _CharacterCard({required this.character});

  Color get _imageBgColor {
    return switch (character.type) {
      'BARISTA' => const Color(0xFFF5EFE6),
      'MUSICIAN' => const Color(0xFFF0EBE5),
      'REGULAR' => const Color(0xFFEBE8F0),
      'WRITER' => const Color(0xFFF0EDE8),
      _ => const Color(0xFFF0EBE0),
    };
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: YueColors.surface,
        borderRadius: BorderRadius.circular(YueRadius.lg),
        boxShadow: [
          BoxShadow(
            color: YueColors.mask.withValues(alpha: 0.04),
            blurRadius: 16,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // 角色插画区域 — 设计稿 320px
          Container(
            width: double.infinity,
            height: 320,
            decoration: BoxDecoration(
              color: _imageBgColor,
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(YueRadius.lg),
              ),
              image: DecorationImage(
                image: AssetImage('assets/images/role/${character.id}.png'),
                fit: BoxFit.cover,
              ),
            ),
            child: Stack(
              children: [
                // 关系标签 — 基于后端返回的 hasRelation 状态动态显示
                if (character.hasRelation)
                  const Positioned(
                    top: 12,
                    right: 12,
                    child: _RelationTag(),
                  ),
                // 未读红点 — 有未读消息时显示
                if (character.hasUnread)
                  Positioned(
                    top: 12,
                    left: 12,
                    child: Container(
                      width: 10,
                      height: 10,
                      decoration: BoxDecoration(
                        color: YueColors.accent,
                        shape: BoxShape.circle,
                      ),
                    ),
                  ),
              ],
            ),
          ),

          // 角色信息
          Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                // 名字 + 年龄
                Text(
                  '${character.name} · ${character.age}岁',
                  style: const TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.w700,
                    color: YueColors.textPrimary,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 4),

                // 职业
                Text(
                  character.occupation,
                  style: const TextStyle(
                    fontSize: 14,
                    color: YueColors.textSecondary,
                  ),
                ),
                const SizedBox(height: 4),

                // 一句话定位
                Text(
                  '「${character.oneLiner}」',
                  style: const TextStyle(
                    fontSize: 14,
                    color: YueColors.textSecondary,
                    height: 1.5,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 20),

                // 开始聊天按钮 — pill 形状
                YuePrimaryButton(
                  text: '开始聊天',
                  onPressed: () => context.push(
                    '/home/chat/${character.id}',
                    extra: {'firstMessage': character.firstMessage},
                  ),
                  icon: const Icon(Icons.chat_bubble_outline, size: 18),
                  backgroundColor: YueColors.primary,
                ),
                const SizedBox(height: 8),

                // 角色档案按钮 — 次要按钮
                SizedBox(
                  width: double.infinity,
                  height: 40,
                  child: OutlinedButton(
                    onPressed: () => context.push('/home/profile/${character.id}'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: YueColors.textSecondary,
                      side: const BorderSide(
                        color: YueColors.textSecondary,
                        width: 1.5,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(24),
                      ),
                    ),
                    child: const Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.description_outlined, size: 16),
                        SizedBox(width: 4),
                        Text(
                          '角色档案',
                          style: TextStyle(fontSize: 14, fontWeight: FontWeight.w400),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ── 关系标签 ──

class _RelationTag extends StatelessWidget {
  const _RelationTag();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
      decoration: BoxDecoration(
        color: YueColors.accent,
        borderRadius: BorderRadius.circular(12),
      ),
      child: const Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.favorite, color: Colors.white, size: 12),
          SizedBox(width: 3),
          Text(
            '已建立关系',
            style: TextStyle(
              fontSize: 11,
              color: Colors.white,
            ),
          ),
        ],
      ),
    );
  }
}


