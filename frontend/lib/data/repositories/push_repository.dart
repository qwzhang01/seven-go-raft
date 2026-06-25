import '../../services/api_client.dart';

/// 推送通知 Repository 接口 — 对应后端 POST /push/tokens
abstract class PushRepository {
  /// 注册推送 Token
  Future<void> registerToken({
    required String token,
    required String platform,
    String? deviceId,
  });
}

/// 推送通知 Repository 实现
class PushRepositoryImpl implements PushRepository {
  final ApiClient _apiClient;

  PushRepositoryImpl({required ApiClient apiClient}) : _apiClient = apiClient;

  @override
  Future<void> registerToken({
    required String token,
    required String platform,
    String? deviceId,
  }) async {
    await _apiClient.post('/v1/push/tokens', body: {
      'token': token,
      'platform': platform,
      if (deviceId != null) 'deviceId': deviceId,
    });
  }
}
