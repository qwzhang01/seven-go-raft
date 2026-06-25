import 'package:flutter/material.dart';
import '../data/repositories/chat_repository.dart';
import '../models/chat_message.dart';
import '../models/chat_session.dart';
import '../services/api_client.dart';

/// Chat provider — manages session list, current session, messages
/// 每个会话的消息独立缓存，避免跨会话消息串扰
class ChatProvider extends ChangeNotifier {
  final ChatRepository _chatRepository;

  ChatProvider({required ChatRepository chatRepository})
      : _chatRepository = chatRepository;

  List<ChatSession> _sessions = [];
  List<ChatSession> get sessions => _sessions;

  ChatSession? _currentSession;
  ChatSession? get currentSession => _currentSession;

  /// ── 按会话 ID 缓存消息，避免全局 _messages 被不同会话覆盖 ──
  final Map<int, List<ChatMessage>> _messagesBySession = {};

  /// 获取指定会话的消息列表（如果缓存中没有则返回空列表）
  List<ChatMessage> getMessagesForSession(int sessionId) {
    return List.from(_messagesBySession[sessionId] ?? []);
  }

  /// 当前活跃会话 ID — 用于 sendMessage/regenerate 等操作的上下文
  int? _activeSessionId;

  /// 全局 messages 保留向后兼容（返回当前活跃会话的消息）
  List<ChatMessage> _messages = [];
  List<ChatMessage> get messages => _messages;

  bool _isSending = false;
  bool get isSending => _isSending;

  bool _isLoading = false;
  bool get isLoading => _isLoading;

  String? _errorMessage;
  String? get errorMessage => _errorMessage;

  /// Fetch all sessions
  Future<void> fetchSessions() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      _sessions = await _chatRepository.listSessions();
    } on ApiException catch (e) {
      _errorMessage = e.message;
    } catch (e) {
      _errorMessage = e.toString();
    }

    _isLoading = false;
    notifyListeners();
  }

  /// Create a new session with a character
  Future<ChatSession?> createSession(int characterId) async {
    try {
      final session = await _chatRepository.createSession(characterId);
      _sessions.insert(0, session);
      notifyListeners();
      return session;
    } on ApiException catch (e) {
      _errorMessage = e.message;
      notifyListeners();
      return null;
    }
  }

  /// Load messages for a session
  /// 会将消息存入会话级别缓存 _messagesBySession[sessionId]，并设为当前活跃会话
  Future<void> loadHistory(int sessionId, {int? before, int limit = 50}) async {
    _isLoading = true;
    _errorMessage = null;
    _activeSessionId = sessionId;
    notifyListeners();

    try {
      final raw = await _chatRepository.getMessages(sessionId, before: before, limit: limit);
      // 后端 getMessageHistory 返回 orderByDesc(createdAt)（新→旧），需反转为时间正序（旧→新）
      final messages = raw.reversed.toList();
      _messagesBySession[sessionId] = messages;
      _messages = List.from(messages); // 同步到全局 _messages 保持向后兼容
    } on ApiException catch (e) {
      _errorMessage = e.message;
    } catch (e) {
      _errorMessage = e.toString();
    }

    _isLoading = false;
    notifyListeners();
  }

  /// Send a message
  /// 会将消息变更写入当前活跃会话的缓存 _messagesBySession[_activeSessionId]
  Future<void> sendMessage(int sessionId, String content) async {
    _isSending = true;
    _errorMessage = null;
    _activeSessionId = sessionId;

    // Add optimistic message
    final optimisticMsg = ChatMessage(
      id: 'temp-${DateTime.now().millisecondsSinceEpoch}',
      sessionId: sessionId.toString(),
      role: MessageRole.user,
      content: content,
      timestamp: DateTime.now(),
      status: MessageStatus.sending,
    );

    // 写入会话缓存
    _messagesBySession.update(sessionId, (list) => List.from(list)..add(optimisticMsg), ifAbsent: () => [optimisticMsg]);
    _messages = List.from(_messagesBySession[sessionId]!); // 同步到全局 _messages
    notifyListeners();

    try {
      final result = await _chatRepository.sendMessage(sessionId, content);

      // 移除乐观消息，添加后端确认的用户消息和 AI 回复
      final sessionMessages = List<ChatMessage>.from(_messagesBySession[sessionId] ?? []);
      sessionMessages.remove(optimisticMsg);
      sessionMessages.add(result.userMessage);
      sessionMessages.addAll(result.assistantMessages);
      _messagesBySession[sessionId] = sessionMessages;
      _messages = List.from(sessionMessages); // 同步到全局 _messages
    } on ApiException catch (e) {
      // Mark optimistic message as failed
      final sessionMessages = List<ChatMessage>.from(_messagesBySession[sessionId] ?? []);
      final failedIndex = sessionMessages.indexWhere((m) => m.id == optimisticMsg.id);
      if (failedIndex >= 0) {
        sessionMessages[failedIndex] = ChatMessage(
          id: optimisticMsg.id,
          sessionId: optimisticMsg.sessionId,
          role: optimisticMsg.role,
          content: optimisticMsg.content,
          timestamp: optimisticMsg.timestamp,
          status: MessageStatus.failed,
          errorMessage: e.message,
        );
        _messagesBySession[sessionId] = sessionMessages;
        _messages = List.from(sessionMessages);
      }
      _errorMessage = e.message;
    } catch (e) {
      _errorMessage = e.toString();
    }

    _isSending = false;
    notifyListeners();
  }

  /// Delete a session
  /// 同时清理该会话的消息缓存
  Future<void> deleteSession(int sessionId) async {
    try {
      await _chatRepository.deleteSession(sessionId);
      _sessions.removeWhere((s) => s.id == sessionId);
      _messagesBySession.remove(sessionId); // 清理会话缓存
      if (_currentSession?.id == sessionId) {
        _currentSession = null;
        _messages = [];
        _activeSessionId = null;
      } else if (_activeSessionId == sessionId) {
        _activeSessionId = null;
        _messages = [];
      }
      notifyListeners();
    } on ApiException catch (e) {
      _errorMessage = e.message;
      notifyListeners();
    }
  }

  /// Set current session
  /// 同时切换 _messages 为目标会话的缓存消息
  void setCurrentSession(ChatSession? session) {
    _currentSession = session;
    if (session != null) {
      _activeSessionId = session.id;
      _messages = List.from(_messagesBySession[session.id] ?? []);
    } else {
      _activeSessionId = null;
    }
    notifyListeners();
  }

  /// Total unread count
  int get totalUnreadCount => _sessions.fold(0, (sum, s) => sum + s.unreadCount);

  /// 重新生成回复
  /// 操作当前活跃会话的消息缓存
  Future<void> regenerate(int sessionId, String messageId) async {
    _errorMessage = null;
    _activeSessionId = sessionId;
    notifyListeners();

    try {
      final newMsg = await _chatRepository.regenerate(sessionId, messageId);
      // 操作会话级别的缓存
      final sessionMessages = List<ChatMessage>.from(_messagesBySession[sessionId] ?? []);
      // 移除原始 AI 消息，添加新生成的消息
      final originalIndex = sessionMessages.indexWhere((m) => m.id == messageId);
      if (originalIndex >= 0) {
        sessionMessages.removeAt(originalIndex);
      }
      sessionMessages.add(newMsg);
      _messagesBySession[sessionId] = sessionMessages;
      _messages = List.from(sessionMessages); // 同步到全局 _messages
      notifyListeners();
    } on ApiException catch (e) {
      _errorMessage = e.message;
      notifyListeners();
    } catch (e) {
      _errorMessage = e.toString();
      notifyListeners();
    }
  }

  /// 举报消息
  Future<bool> report(int sessionId, String messageId, {required String reason, String? detail}) async {
    try {
      return await _chatRepository.report(sessionId, messageId, reason: reason, detail: detail);
    } on ApiException catch (e) {
      _errorMessage = e.message;
      notifyListeners();
      return false;
    }
  }
}
