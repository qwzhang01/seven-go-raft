import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../models/character.dart';
import '../models/chat_message.dart';
import '../models/chat_session.dart';
import '../models/relation.dart';
import '../providers/character_provider.dart';
import '../providers/chat_provider.dart';
import '../providers/relation_provider.dart';
import '../theme/colors.dart';
import '../theme/spacing.dart';
import '../theme/typography.dart';
import '../utils/time_format.dart';
import '../widgets/chat_bubble.dart';
import '../widgets/action_description.dart';
import '../widgets/scene_indicator.dart';
import '../widgets/typing_indicator.dart';
import '../widgets/yue_bottom_sheet.dart';
import '../widgets/yue_primary_button.dart';
import '../widgets/yue_sub_page_app_bar.dart';

/// 月下 · 聊天页 ⭐ 核心页面
/// 1v1 聊天 + 动作描述 + 场景标识 + 建立关系浮层
class ChatPage extends StatefulWidget {
  final String characterId;

  const ChatPage({super.key, required this.characterId});

  @override
  State<ChatPage> createState() => _ChatPageState();
}

class _ChatPageState extends State<ChatPage> {
  final _messageController = TextEditingController();
  final _scrollController = ScrollController();
  final _focusNode = FocusNode();

  bool _isTyping = false;
  bool _showRelationCard = false;
  int _messageCount = 0; // 当前会话轮数

  late Character _character;
  RelationStatus _relationStatus = RelationStatus.browsing;

  // 当前后端返回的 sessionId（用于 API 调用）
  int? _serverSessionId;

  @override
  void initState() {
    super.initState();
    // 从 CharacterProvider 获取角色数据
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final characterProvider = context.read<CharacterProvider>();
      // 确保角色列表已从后端加载
      if (characterProvider.characters.isEmpty) {
        await characterProvider.fetchCharacters();
      }
      final character = characterProvider.getCharacterById(int.parse(widget.characterId));
      if (character != null && mounted) {
        setState(() => _character = character);
      }
      _loadHistoryFromBackend();
    });
  }

  /// 从后端加载聊天历史
  /// 使用 ChatProvider 的会话级别缓存，避免跨会话消息串扰
  Future<void> _loadHistoryFromBackend() async {
    final chatProvider = context.read<ChatProvider>();

    // 尝试获取已有会话，如果没有则创建新会话
    await chatProvider.fetchSessions();

    // 查找与当前角色的已有会话
    final existingSession = chatProvider.sessions.firstWhere(
      (s) => s.characterId.toString() == widget.characterId,
      orElse: () => ChatSession(id: -1, userId: -1, characterId: -1, characterName: '', characterEmoji: '', characterOccupation: ''),
    );

    if (existingSession.id != -1) {
      // 已有会话，加载历史消息
      _serverSessionId = existingSession.id;
      // 设置当前活跃会话（切换 Provider 的内部状态）
      chatProvider.setCurrentSession(existingSession);
      await chatProvider.loadHistory(existingSession.id);
      if (mounted) {
        setState(() {
          // 从 Provider 获取当前会话的消息（已按会话隔离）
          _messages = chatProvider.getMessagesForSession(existingSession.id);
          _messageCount = _messages.where((m) => m.role == MessageRole.user).length;
        });
        // 加载历史后滚动到最新消息
        _scrollToBottom();
      }
    } else {
      // 没有已有会话，创建新会话
      final newSession = await chatProvider.createSession(int.parse(widget.characterId));
      if (newSession != null && mounted) {
        _serverSessionId = newSession.id;
        chatProvider.setCurrentSession(newSession);
        setState(() {
          _messages = [];
        });
      }
    }

    // 检查关系状态
    final relationProvider = context.read<RelationProvider>();
    await relationProvider.fetchRelations();
    if (mounted) {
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
      if (relation.characterId != -1) {
        setState(() => _relationStatus = RelationStatus.established);
      }
    }
  }

  List<ChatMessage> _messages = [];

  @override
  void dispose() {
    _messageController.dispose();
    _scrollController.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  void _sendMessage() {
    final text = _messageController.text.trim();
    if (text.isEmpty) return;

    _messageController.clear();

    // 调用 Provider.sendMessage — 内部同步部分会添加乐观消息并 notifyListeners
    // 不再本地 _messages.add()，避免与 Provider 的乐观更新重复
    final chatProvider = context.read<ChatProvider>();
    if (_serverSessionId != null) {
      final future = chatProvider.sendMessage(_serverSessionId!, text);

      // Provider 在 await 之前已添加乐观消息到会话缓存，立即同步到本地列表
      setState(() {
        _messages = chatProvider.getMessagesForSession(_serverSessionId!);
        _messageCount = _messages.where((m) => m.role == MessageRole.user).length;
        _isTyping = true;
      });
      _scrollToBottom();

      // 检查是否触发建立关系浮层（≥ 5 轮 + 未建立关系）
      if (_messageCount >= 5 && _relationStatus != RelationStatus.established) {
        Future.delayed(const Duration(seconds: 2), () {
          if (mounted && _relationStatus != RelationStatus.established) {
            setState(() => _showRelationCard = true);
          }
        });
      }

      // 等待后端返回，同步最终消息（后端确认消息 + AI 回复）
      future.then((_) {
        if (mounted) {
          setState(() {
            _isTyping = false;
            // 从会话级别缓存获取消息，避免跨会话串扰
            _messages = chatProvider.getMessagesForSession(_serverSessionId!);
            _messageCount = _messages.where((m) => m.role == MessageRole.user).length;
          });
        }
      }).catchError((e) {
        if (mounted) {
          setState(() {
            _isTyping = false;
            _messages = chatProvider.getMessagesForSession(_serverSessionId!);
          });
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('发送失败: $e'), backgroundColor: YueColors.danger),
          );
        }
      });
    }
  }

  void _scrollToBottom() {
    Future.delayed(const Duration(milliseconds: 100), () {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  void _showMessageMenu(ChatMessage message) {
    showYueBottomSheet(
      context: context,
      builder: (_) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: YueSpacing.sm),
            ListTile(
              leading: const Icon(Icons.copy_outlined, color: YueColors.textPrimary),
              title: const Text('复制'),
              onTap: () {
                // TODO: copy to clipboard
                Navigator.pop(context);
              },
            ),
            if (message.role == MessageRole.assistant)
              ListTile(
                leading: const Icon(Icons.refresh, color: YueColors.textPrimary),
                title: const Text('不喜欢这个回复'),
                onTap: () {
                  Navigator.pop(context);
                  _regenerateLastAiMessage();
                },
              ),
            ListTile(
              leading: const Icon(Icons.flag_outlined, color: YueColors.danger),
              title: Text('举报', style: const TextStyle(color: YueColors.danger)),
              onTap: () => Navigator.pop(context),
            ),
            const SizedBox(height: YueSpacing.lg),
          ],
        ),
      ),
    );
  }

  void _regenerateLastAiMessage() {
    setState(() {
      for (var i = _messages.length - 1; i >= 0; i--) {
        if (_messages[i].role == MessageRole.assistant) {
          _messages.removeAt(i);
          break;
        }
      }
      _isTyping = true;
    });

    // 调用后端 API 重新生成
    final chatProvider = context.read<ChatProvider>();
    if (_serverSessionId != null) {
      // 找到最后一条 AI 消息的 ID
      String? lastAiMessageId;
      for (var i = _messages.length - 1; i >= 0; i--) {
        if (_messages[i].role == MessageRole.assistant) {
          lastAiMessageId = _messages[i].id;
          break;
        }
      }
      if (lastAiMessageId != null) {
        chatProvider.regenerate(_serverSessionId!, lastAiMessageId).then((_) {
          if (mounted) {
            setState(() {
              _isTyping = false;
              // 从会话级别缓存获取消息
              _messages = chatProvider.getMessagesForSession(_serverSessionId!);
            });
          }
        }).catchError((e) {
          if (mounted) {
            setState(() => _isTyping = false);
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text('重新生成失败: $e'), backgroundColor: YueColors.danger),
            );
          }
        });
      }
    }
  }

  void _establishRelation() {
    // 调用后端 API 建立关系
    final relationProvider = context.read<RelationProvider>();
    final chatProvider = context.read<ChatProvider>();
    final characterId = int.parse(widget.characterId);
    relationProvider.establish(characterId).then((relation) {
      if (mounted) {
        if (relation != null) {
          setState(() {
            _showRelationCard = false;
            _relationStatus = RelationStatus.established;
            // 从会话级别缓存获取消息
            if (_serverSessionId != null) {
              _messages = chatProvider.getMessagesForSession(_serverSessionId!);
            }
          });
          _scrollToBottom();
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('建立关系失败，请重试'),
              backgroundColor: YueColors.danger,
            ),
          );
        }
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: YueSubPageAppBar(
        title: '',
        titleWidget: Row(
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
            // 角色头像（小圆形）
            Container(
              width: 32,
              height: 32,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                image: DecorationImage(
                  image: AssetImage(_character.avatarImagePath),
                  fit: BoxFit.cover,
                ),
              ),
            ),
            const SizedBox(width: 8),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  _character.name,
                  style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w600),
                ),
                // 在线状态指示
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 6,
                      height: 6,
                      decoration: BoxDecoration(
                        color: YueColors.accent,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 4),
                    Text(
                      _character.occupation.split(' ').last,
                      style: const TextStyle(fontSize: 12, color: YueColors.textSecondary),
                    ),
                  ],
                ),
              ],
            ),
          ],
        ),
        actions: [
          PopupMenuButton<String>(
            icon: const Icon(Icons.more_horiz),
            onSelected: (v) {
              switch (v) {
                case 'profile':
          context.push('/home/profile/${_character.id}');
                  break;
                case 'relation':
                  if (_relationStatus != RelationStatus.established) {
                    setState(() => _showRelationCard = true);
                  }
                  break;
                case 'clear':
                  _showClearConfirm();
                  break;
              }
            },
            itemBuilder: (_) => [
              const PopupMenuItem(value: 'profile', child: Text('查看角色档案')),
              PopupMenuItem(
                value: 'relation',
                child: Row(children: [
                  Icon(
                    _relationStatus == RelationStatus.established
                        ? Icons.favorite
                        : Icons.favorite_outline,
                    size: 16,
                    color: YueColors.accent,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    _relationStatus == RelationStatus.established
                        ? '已建立关系'
                        : '建立关系',
                  ),
                ]),
              ),
              const PopupMenuItem(value: 'clear', child: Text('清空聊天')),
            ],
          ),
        ],
      ),
      body: Column(
        children: [
          // 场景标识条
          SceneIndicator(
            sceneName: _character.location,
            atmosphere: '午后阳光透过百叶窗，咖啡机在身后冒着蒸汽。${_character.name}在你的杯子上多拉了一朵花。',
            hasRelation: _relationStatus == RelationStatus.established,
          ),

          const Divider(height: 1),

          // 消息列表
          Expanded(
            child: GestureDetector(
              onTap: () => _focusNode.unfocus(),
              child: ListView.builder(
                controller: _scrollController,
                padding: const EdgeInsets.only(bottom: YueSpacing.lg),
                itemCount: _messages.length + (_isTyping ? 1 : 0),
                itemBuilder: (_, i) {
                  if (i == _messages.length && _isTyping) {
                    return const TypingIndicator();
                  }
                  final msg = _messages[i];
                  final prevTime = i > 0 ? _messages[i - 1].timestamp : null;
                  final showTime = msg.shouldShowTimestamp(prevTime);

                  return Column(
                    children: [
                      if (showTime && msg.timestamp != null)
          TimeStampDivider(timeText: formatChatTime(msg.timestamp!)),
                      if (msg.isAction)
                        ActionDescription(text: msg.content)
                      else
                        ChatBubble(
                          content: msg.content,
                          isUser: msg.role == MessageRole.user,
                          avatarIcon: msg.role == MessageRole.assistant
                              ? _character.icon
                              : null,
                          avatarColor: msg.role == MessageRole.assistant
                              ? Color(int.parse(_character.avatarColor))
                              : null,
                          avatarImagePath: msg.role == MessageRole.assistant
                              ? _character.avatarImagePath
                              : null,
                          status: msg.status,
                          onLongPress: () => _showMessageMenu(msg),
                        ),
                    ],
                  );
                },
              ),
            ),
          ),

          // 建立关系浮层
          if (_showRelationCard)
            _RelationCard(
              characterName: _character.name,
              onEstablish: _establishRelation,
              onDismiss: () => setState(() => _showRelationCard = false),
            ).animate().slideY(begin: 1, end: 0, duration: 400.ms, curve: Curves.easeOut),

          // 输入区
          Container(
            padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
            decoration: const BoxDecoration(
              color: Colors.white,
              border: Border(top: BorderSide(color: YueColors.divider, width: 0.5)),
            ),
            child: SafeArea(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Expanded(
                    child: Container(
                      constraints: const BoxConstraints(maxHeight: 120),
                      decoration: BoxDecoration(
                        color: YueColors.surfaceWarm,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: TextField(
                        controller: _messageController,
                        focusNode: _focusNode,
                        maxLines: 6,
                        minLines: 1,
                        style: const TextStyle(
                          fontSize: 16,
                          color: YueColors.textPrimary,
                        ),
                        decoration: const InputDecoration(
                          hintText: '输入消息…',
                          hintStyle: TextStyle(color: YueColors.textTertiary),
                          border: InputBorder.none,
                          contentPadding: EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 10,
                          ),
                        ),
                        textInputAction: TextInputAction.send,
                        onSubmitted: (_) => _sendMessage(),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  GestureDetector(
                    onTap: _sendMessage,
                    child: Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: _messageController.text.trim().isNotEmpty
                            ? YueColors.primary
                            : YueColors.textTertiary,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: const Icon(
                        Icons.arrow_upward,
                        color: Color(0xFFF5F0E8),
                        size: 20,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _showClearConfirm() {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('清空聊天'),
        content: Text('确定要清空与${_character.name}的所有聊天记录吗？'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('取消')),
          TextButton(
            onPressed: () {
              setState(() => _messages.clear());
              Navigator.pop(context);
            },
            child: Text('清空', style: const TextStyle(color: YueColors.danger)),
          ),
        ],
      ),
    );
  }

}

// ── 建立关系浮层 ──

class _RelationCard extends StatelessWidget {
  final String characterName;
  final VoidCallback onEstablish;
  final VoidCallback onDismiss;

  const _RelationCard({
    required this.characterName,
    required this.onEstablish,
    required this.onDismiss,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.fromLTRB(YueSpacing.lg, 0, YueSpacing.lg, YueSpacing.lg),
      padding: const EdgeInsets.all(YueSpacing.lg),
      decoration: BoxDecoration(
        color: YueColors.surface,
        borderRadius: BorderRadius.circular(YueRadius.lg),
        border: Border.all(color: YueColors.accent.withValues(alpha: 0.3)),
        boxShadow: [
          BoxShadow(
            color: YueColors.mask.withValues(alpha: 0.1),
            blurRadius: 12,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // 标题行
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 20,
                height: 20,
                decoration: BoxDecoration(
                  color: YueColors.accent.withValues(alpha: 0.15),
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.favorite, color: YueColors.accent, size: 12),
              ),
              const SizedBox(width: YueSpacing.sm),
              Text(
                '想和$characterName建立更深的联系吗？',
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: YueColors.textPrimary,
                ),
              ),
            ],
          ),
          const SizedBox(height: YueSpacing.sm),
          Text(
            '他会用专属称呼叫你\n他会记得你们的所有对话',
            style: YueTypography.caption.copyWith(height: 1.5),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: YueSpacing.md),
          YuePrimaryButtonSmall(
            text: '建立关系',
            onPressed: onEstablish,
          ),
          const SizedBox(height: YueSpacing.sm),
          GestureDetector(
            onTap: onDismiss,
            child: Text(
              '先不了',
              style: YueTypography.caption.copyWith(
                color: YueColors.textTertiary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
