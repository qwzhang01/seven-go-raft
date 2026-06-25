import '../../services/api_client.dart';

/// 反馈 Repository 接口 — 对应后端 POST /feedback
abstract class FeedbackRepository {
  /// 提交反馈
  Future<String> submit({
    required String category,
    required String content,
    String? contact,
  });
}

/// 反馈 Repository 实现
class FeedbackRepositoryImpl implements FeedbackRepository {
  final ApiClient _apiClient;

  FeedbackRepositoryImpl({required ApiClient apiClient}) : _apiClient = apiClient;

  @override
  Future<String> submit({
    required String category,
    required String content,
    String? contact,
  }) async {
    final response = await _apiClient.post('/v1/feedback', body: {
      'category': category,
      'content': content,
      if (contact != null) 'contact': contact,
    });
    final data = response['data'] as Map<String, dynamic>? ?? response;
    return data['feedbackId'] as String? ?? '';
  }
}
