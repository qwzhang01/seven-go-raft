import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../models/chat_session.dart';
import '../providers/chat_provider.dart';
import '../theme/colors.dart';
import '../theme/spacing.dart';
import '../theme/typography.dart';
import '../utils/time_format.dart';
import '../widgets/bottom_nav.dart';
import '../widgets/character_avatar.dart';
import 'my_page.dart';
import 'plaza_page.dart';

/// 月下 · 首页 — 3 Tab：聊天列表 / 广场 / 我的
class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  int _currentTab = 0;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(
        index: _currentTab,
        children: [
          _ChatListTab(onSwitchToPlaza: () => setState(() => _currentTab = 1)),
          const PlazaPage(),
          MyPage(),
        ],
      ),
      bottomNavigationBar: YueBottomNav(
        currentIndex: _currentTab,
        onTap: (i) => setState(() => _currentTab = i),
      ),
    );
  }
}

// ────────────────────────────────────────────
// Tab 1 · 聊天列表
// ────────────────────────────────────────────

class _ChatListTab extends StatefulWidget {
  final VoidCallback onSwitchToPlaza;
  const _ChatListTab({required this.onSwitchToPlaza});

  @override
  State<_ChatListTab> createState() => _ChatListTabState();
}

class _ChatListTabState extends State<_ChatListTab> {
  @override
  void initState() {
    super.initState();
    // 从后端加载会话列表
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final chatProvider = context.read<ChatProvider>();
      chatProvider.fetchSessions();
    });
  }

  @override
  Widget build(BuildContext context) {
    final chatProvider = context.watch<ChatProvider>();
    final sessions = chatProvider.sessions;

    return Scaffold(
      appBar: AppBar(
        title: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            // 月亮 Logo
            Container(
              width: 28,
              height: 28,
              decoration: BoxDecoration(
                image: const DecorationImage(
                  image: AssetImage('assets/images/moon-overlap.png'),
                  fit: BoxFit.contain,
                ),
                borderRadius: BorderRadius.circular(14),
              ),
            ),
            const SizedBox(width: 8),
            const Text('月下'),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.add_circle_outline, size: 24),
            onPressed: widget.onSwitchToPlaza, // 跳广场
            tooltip: '去广场认识角色',
          ),
        ],
      ),
      body: sessions.isEmpty ? _buildEmptyState() : _buildChatList(sessions),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: YueSpacing.xxl),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            // 月亮图片（大号、带光晕）
            Container(
              width: 80,
              height: 80,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  colors: [
                    YueColors.accent.withValues(alpha: 0.15),
                    YueColors.accent.withValues(alpha: 0.0),
                  ],
                  radius: 0.8,
                ),
              ),
              child: Center(
                child: Container(
                  width: 40,
                  height: 40,
                  decoration: const BoxDecoration(
                    image: DecorationImage(
                      image: AssetImage('assets/images/moon-overlap.png'),
                      fit: BoxFit.contain,
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: YueSpacing.xl),
            Text(
              '还没有和任何人聊过',
              style: YueTypography.body.copyWith(
                color: YueColors.textSecondary,
              ),
            ),
            const SizedBox(height: YueSpacing.sm),
            GestureDetector(
              onTap: widget.onSwitchToPlaza,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    '去广场看看吧',
                    style: YueTypography.caption.copyWith(
                      color: YueColors.accent,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(width: 4),
                  Icon(
                    Icons.chevron_right,
                    size: 18,
                    color: YueColors.accent,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildChatList(List<ChatSession> sessions) {
    return ListView.separated(
      padding: const EdgeInsets.only(top: YueSpacing.sm),
      itemCount: sessions.length + 1, // +1 for bottom guide
      separatorBuilder: (_, __) => const Divider(indent: 76),
      itemBuilder: (_, i) {
        if (i == sessions.length) return _buildPlazaGuide();
        return _ChatListItem(session: sessions[i]);
      },
    );
  }

  Widget _buildPlazaGuide() {
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: YueSpacing.lg,
        vertical: YueSpacing.xl,
      ),
      child: Column(
        children: [
          const Divider(),
          const SizedBox(height: YueSpacing.lg),
          Text(
            '还没有聊过？',
            style: YueTypography.caption.copyWith(
              color: YueColors.textSecondary,
            ),
          ),
          const SizedBox(height: YueSpacing.md),
          InkWell(
            onTap: widget.onSwitchToPlaza,
            child: Container(
              padding: const EdgeInsets.symmetric(
                horizontal: YueSpacing.lg,
                vertical: YueSpacing.md,
              ),
              decoration: BoxDecoration(
                color: YueColors.surfaceWarm,
                borderRadius: BorderRadius.circular(YueRadius.md),
              ),
              child: const Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.theater_comedy, size: 20, color: YueColors.primary),
                  SizedBox(width: YueSpacing.sm),
                  Text(
                    '去广场看看其他角色',
                    style: TextStyle(
                      color: YueColors.primary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  SizedBox(width: YueSpacing.xs),
                  Icon(Icons.chevron_right, color: YueColors.primary, size: 20),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ── 聊天列表项 ──

class _ChatListItem extends StatelessWidget {
  final ChatSession session;

  const _ChatListItem({required this.session});

  @override
  Widget build(BuildContext context) {
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(
        horizontal: YueSpacing.lg,
        vertical: YueSpacing.sm,
      ),
      leading: Stack(
        children: [
          CharacterAvatar(
            icon: _emojiToIcon(session.characterEmoji),
            avatarColor: _getAvatarColor(session.characterEmoji),
            size: CharacterAvatarSize.md,
            badgeCount: session.unreadCount > 0 ? session.unreadCount : null,
            imagePath: 'assets/images/role/${session.characterId}.png',
          ),
        ],
      ),
      title: Row(
        children: [
          Text(
            session.characterName,
            style: const TextStyle(
              fontWeight: FontWeight.w600,
              fontSize: 16,
            ),
          ),
          if (session.hasRelation) ...[
            const SizedBox(width: 4),
            const Icon(Icons.favorite, color: YueColors.accent, size: 12),
          ],
        ],
      ),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            session.characterOccupation,
            style: YueTypography.small,
          ),
          if (session.lastMessage != null) ...[
            const SizedBox(height: 2),
            Text(
              session.lastMessage!,
              style: YueTypography.caption.copyWith(
                color: YueColors.textSecondary,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ],
      ),
      trailing: session.lastMessageAt != null
          ? Text(
              formatChatTime(DateTime.tryParse(session.lastMessageAt!) ?? DateTime.now()),
              style: YueTypography.small,
            )
          : null,
              onTap: () => context.push('/home/chat/${session.characterId}'),
    );
  }

  Color _getAvatarColor(String emoji) {
    switch (emoji) {
      case 'coffee':
      case 'BARISTA': return const Color(0xFF6B4E3D);
      case 'music':
      case 'MUSICIAN': return const Color(0xFF5A6A7A);
      case 'computer':
      case 'REGULAR': return const Color(0xFF4A5A6E);
      case 'book':
      case 'WRITER': return const Color(0xFF7A8A9A);
      default: return const Color(0xFF8B7E74);
    }
  }

  static IconData _emojiToIcon(String emoji) {
    switch (emoji) {
      case 'coffee':
      case 'BARISTA': return Icons.coffee_outlined;
      case 'music':
      case 'MUSICIAN': return Icons.music_note_outlined;
      case 'computer':
      case 'REGULAR': return Icons.computer_outlined;
      case 'book':
      case 'WRITER': return Icons.menu_book_outlined;
      default: return Icons.person_outline;
    }
  }
}

// ────────────────────────────────────────────
// Tab 3 · 我的 — 直接使用 MyPage
// ────────────────────────────────────────────
