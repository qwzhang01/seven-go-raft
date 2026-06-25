import '../../services/api_client.dart';

/// Auth repository interface
abstract class AuthRepository {
  Future<({String accessToken, String refreshToken, String userId})> devLogin();
  Future<({String accessToken, String refreshToken, String userId})> wechatLogin(String code);
  Future<({String accessToken, String refreshToken, String userId})> phoneLogin(String phone, String code);
  Future<String> sendVerificationCode(String phone);
  Future<String> refreshToken();
  Future<void> logout();
  Future<bool> isAuthenticated();
}

/// Auth repository implementation — delegates to ApiClient
class AuthRepositoryImpl implements AuthRepository {
  final ApiClient _apiClient;

  static const String _refreshTokenKey = 'auth_refresh_token';

  AuthRepositoryImpl({required ApiClient apiClient}) : _apiClient = apiClient;

  @override
  Future<({String accessToken, String refreshToken, String userId})> devLogin() async {
    // 开发模式登录：调用同一个 /v1/auth/wechat 端点
    // 后端检测到 dev 环境会跳过微信验证，直接签发 ID=1 测试用户的 JWT
    final response = await _apiClient.post('/v1/auth/wechat', body: {'code': 'avin'});
    final data = response['data'] as Map<String, dynamic>? ?? response;
    final accessToken = data['accessToken'] as String;
    final refreshToken = data['refreshToken'] as String? ?? '';
    final userId = data['userId'].toString();
    await _apiClient.setToken(accessToken);
    await _saveRefreshToken(refreshToken);
    return (accessToken: accessToken, refreshToken: refreshToken, userId: userId);
  }

  @override
  Future<({String accessToken, String refreshToken, String userId})> wechatLogin(String code) async {
    final response = await _apiClient.post('/v1/auth/wechat', body: {'code': code});
    final data = response['data'] as Map<String, dynamic>? ?? response;
    final accessToken = data['accessToken'] as String;
    final refreshToken = data['refreshToken'] as String? ?? '';
    final userId = data['userId'].toString();
    await _apiClient.setToken(accessToken);
    await _saveRefreshToken(refreshToken);
    return (accessToken: accessToken, refreshToken: refreshToken, userId: userId);
  }

  @override
  Future<({String accessToken, String refreshToken, String userId})> phoneLogin(String phone, String code) async {
    final response = await _apiClient.post('/v1/auth/phone', body: {
      'phone': phone,
      'verifyCode': code,
    });
    final data = response['data'] as Map<String, dynamic>? ?? response;
    final accessToken = data['accessToken'] as String;
    final refreshToken = data['refreshToken'] as String? ?? '';
    final userId = data['userId'].toString();
    await _apiClient.setToken(accessToken);
    await _saveRefreshToken(refreshToken);
    return (accessToken: accessToken, refreshToken: refreshToken, userId: userId);
  }

  @override
  Future<String> sendVerificationCode(String phone) async {
    final response = await _apiClient.post('/v1/auth/verify-code', body: {
      'phone': phone,
    });
    final data = response['data'] as Map<String, dynamic>? ?? response;
    return data['codeId'] as String? ?? '';
  }

  @override
  Future<String> refreshToken() async {
    final storedRefreshToken = await _readRefreshToken();
    final response = await _apiClient.post('/v1/auth/refresh', body: {
      'refreshToken': storedRefreshToken,
    });
    final data = response['data'] as Map<String, dynamic>? ?? response;
    final accessToken = data['accessToken'] as String;
    final refreshToken = data['refreshToken'] as String? ?? '';
    await _apiClient.setToken(accessToken);
    await _saveRefreshToken(refreshToken);
    return accessToken;
  }

  @override
  Future<void> logout() async {
    try {
      await _apiClient.post('/v1/auth/logout');
    } catch (_) {
      // Even if the server-side logout fails, we still clear the local token
    }
    await _apiClient.clearToken();
    await _clearRefreshToken();
  }

  @override
  Future<bool> isAuthenticated() async {
    return _apiClient.isAuthenticated;
  }

  // ===== Refresh Token persistence =====

  Future<void> _saveRefreshToken(String token) async {
    await _apiClient.storage.write(key: _refreshTokenKey, value: token);
  }

  Future<String?> _readRefreshToken() async {
    return _apiClient.storage.read(key: _refreshTokenKey);
  }

  Future<void> _clearRefreshToken() async {
    await _apiClient.storage.delete(key: _refreshTokenKey);
  }
}
