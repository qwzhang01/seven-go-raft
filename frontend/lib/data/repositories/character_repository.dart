import '../../services/api_client.dart';
import '../../models/character.dart';

/// Character repository interface
abstract class CharacterRepository {
  Future<List<Character>> listByScene(String sceneId);
  Future<Character> getDetail(int id);
  Future<String> getStatus(int id);
}

/// Character repository implementation — delegates to ApiClient
class CharacterRepositoryImpl implements CharacterRepository {
  final ApiClient _apiClient;

  CharacterRepositoryImpl({required ApiClient apiClient}) : _apiClient = apiClient;

  @override
  Future<List<Character>> listByScene(String sceneId) async {
    final response = await _apiClient.get('/v1/scenes/$sceneId/characters');
    final data = response['data'] as Map<String, dynamic>? ?? response;
    final list = data['characters'] as List<dynamic>? ?? [];
    return list.map((e) => Character.fromJson(e as Map<String, dynamic>)).toList();
  }

  @override
  Future<Character> getDetail(int id) async {
    final response = await _apiClient.get('/v1/characters/$id');
    final data = response['data'] as Map<String, dynamic>? ?? response;
    return Character.fromJson(data);
  }

  @override
  Future<String> getStatus(int id) async {
    final response = await _apiClient.get('/v1/characters/$id/status');
    final data = response['data'] as Map<String, dynamic>? ?? response;
    return data['statusText'] as String? ?? '';
  }
}
