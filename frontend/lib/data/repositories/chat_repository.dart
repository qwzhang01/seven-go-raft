import '../../services/api_client.dart';
import '../../models/chat_message.dart';
import '../../models/chat_session.dart';

/// Chat repository interface
abstract class ChatRepository {
  Future<List<ChatSession>> listSessions();
  Future<ChatSession> createSession(int characterId);
  Future<ChatSession> getSession(int sessionId);
  Future<SendMessageResult> sendMessage(int sessionId, String content);
  Future<List<ChatMessage>> getMessages(int sessionId, {int? before, int limit = 50});
  Future<void> deleteSession(int sessionId);

  /// 重新生成回复 — POST /chat/sessions/:sessionId/messages/:messageId/regenerate
  Future<ChatMessage> regenerate(int sessionId, String messageId);

  /// 举报消息 — POST /chat/sessions/:sessionId/messages/:messageId/report
  Future<bool> report(int sessionId, String messageId, {required String reason, String? detail});
}

/// 发送消息的结果 — 对应后端 POST /.../messages 的出参
class SendMessageResult {
  final ChatMessage userMessage;
  final List<ChatMessage> assistantMessages; // 可能有多条AI回复
  final int? quotaRemaining;

  const SendMessageResult({
    required this.userMessage,
    required this.assistantMessages,
    this.quotaRemaining,
  });
}

/// Chat repository implementation — delegates to ApiClient
class ChatRepositoryImpl implements ChatRepository {
  final ApiClient _apiClient;

  ChatRepositoryImpl({required ApiClient apiClient}) : _apiClient = apiClient;

  @override
  Future<List<ChatSession>> listSessions() async {
    final response = await _apiClient.get('/v1/chat/sessions');
    final data = response['data'] as Map<String, dynamic>? ?? response;
    final list = (data['items'] ?? data['sessions'] ?? data) as List<dynamic>;
    return list.map((e) => ChatSession.fromJson(e as Map<String, dynamic>)).toList();
  }

  @override
  Future<ChatSession> createSession(int characterId) async {
    final response = await _apiClient.post('/v1/chat/sessions', body: {
      'characterId': characterId,
    });
    final data = response['data'] as Map<String, dynamic>? ?? response;
    return ChatSession.fromJson(data);
  }

  @override
  Future<ChatSession> getSession(int sessionId) async {
    final response = await _apiClient.get('/v1/chat/sessions/$sessionId');
    final data = response['data'] as Map<String, dynamic>? ?? response;
    return ChatSession.fromJson(data);
  }

  @override
  Future<SendMessageResult> sendMessage(int sessionId, String content) async {
    final response = await _apiClient.post(
      '/v1/chat/sessions/$sessionId/messages',
      body: {'content': content, 'type': 'text'},
    );
    final data = response['data'] as Map<String, dynamic>? ?? response;

    // 解析用户确认消息
    final userMsgData = data['userMessage'] as Map<String, dynamic>;
    final userMessage = ChatMessage.fromJson(userMsgData);

    // 解析 AI 回复（可能有多条）
    final assistantMessages = <ChatMessage>[];
    if (data['assistantMessage'] != null) {
      assistantMessages.add(
        ChatMessage.fromJson(data['assistantMessage'] as Map<String, dynamic>),
      );
    }
    if (data['assistantMessage2'] != null) {
      assistantMessages.add(
        ChatMessage.fromJson(data['assistantMessage2'] as Map<String, dynamic>),
      );
    }

    final quotaRemaining = data['quotaRemaining'] as int?;

    return SendMessageResult(
      userMessage: userMessage,
      assistantMessages: assistantMessages,
      quotaRemaining: quotaRemaining,
    );
  }

  @override
  Future<List<ChatMessage>> getMessages(int sessionId, {int? before, int limit = 50}) async {
    final query = <String, String>{
      'limit': limit.toString(),
    };
    if (before != null) {
      query['before'] = before.toString();
    }
    final response = await _apiClient.get(
      '/v1/chat/sessions/$sessionId/messages',
      query: query,
    );
    final data = response['data'] as Map<String, dynamic>? ?? response;
    final list = (data['items'] ?? data['messages'] ?? data) as List<dynamic>;
    return list.map((e) => ChatMessage.fromJson(e as Map<String, dynamic>)).toList();
  }

  @override
  Future<void> deleteSession(int sessionId) async {
    await _apiClient.delete('/v1/chat/sessions/$sessionId');
  }

  @override
  Future<ChatMessage> regenerate(int sessionId, String messageId) async {
    final response = await _apiClient.post(
      '/v1/chat/sessions/$sessionId/messages/$messageId/regenerate',
    );
    final data = response['data'] as Map<String, dynamic>? ?? response;
    final newMsgData = (data['newMessage'] ?? data) as Map<String, dynamic>;
    return ChatMessage.fromJson(newMsgData);
  }

  @override
  Future<bool> report(int sessionId, String messageId, {required String reason, String? detail}) async {
    await _apiClient.post(
      '/v1/chat/sessions/$sessionId/messages/$messageId/report',
      body: {'reason': reason, if (detail != null) 'detail': detail},
    );
    return true;
  }
}
