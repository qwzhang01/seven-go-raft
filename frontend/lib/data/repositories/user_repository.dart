import '../../services/api_client.dart';
import '../../providers/user_provider.dart';

/// User repository interface
abstract class UserRepository {
  Future<UserProfile> getProfile();
  Future<UserProfile> updateProfile({
    String? nickname,
    String? bio,
    String? gender,
    String? birthday,
  });
  Future<String?> uploadAvatar(String filePath);
}

/// User repository implementation — delegates to ApiClient
class UserRepositoryImpl implements UserRepository {
  final ApiClient _apiClient;

  UserRepositoryImpl({required ApiClient apiClient}) : _apiClient = apiClient;

  @override
  Future<UserProfile> getProfile() async {
    final response = await _apiClient.get('/v1/users/me');
    final data = response['data'] as Map<String, dynamic>? ?? response;
    return UserProfile.fromJson(data);
  }

  @override
  Future<UserProfile> updateProfile({
    String? nickname,
    String? bio,
    String? gender,
    String? birthday,
  }) async {
    final body = <String, dynamic>{};
    if (nickname != null) body['nickname'] = nickname;
    if (bio != null) body['bio'] = bio;
    if (gender != null) body['gender'] = gender;
    if (birthday != null) body['birthday'] = birthday;

    final response = await _apiClient.put('/v1/users/me', body: body);
    final data = response['data'] as Map<String, dynamic>? ?? response;
    return UserProfile.fromJson(data);
  }

  @override
  Future<String?> uploadAvatar(String filePath) async {
    final response = await _apiClient.uploadFile('/v1/users/me/avatar', filePath, fieldName: 'avatar');
    final data = response['data'] as Map<String, dynamic>? ?? response;
    return data['avatarUrl'] as String?;
  }
}
