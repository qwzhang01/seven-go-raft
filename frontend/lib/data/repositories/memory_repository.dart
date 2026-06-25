import '../../services/api_client.dart';
import '../../models/memory.dart';

/// 记忆 Repository 接口 — 对应后端记忆模块
abstract class MemoryRepository {
  /// 获取角色对用户的记忆 — GET /memories/:characterId
  Future<List<MemoryEntry>> getMemories(int characterId);

  /// 更新记忆条目 — PUT /memories/:characterId/:memoryId
  Future<MemoryEntry> updateMemory(int characterId, String memoryId, {
    required String content,
    required String category,
  });

  /// 删除记忆条目 — DELETE /memories/:characterId/:memoryId
  Future<bool> deleteMemory(int characterId, String memoryId);
}

/// 记忆 Repository 实现
class MemoryRepositoryImpl implements MemoryRepository {
  final ApiClient _apiClient;

  MemoryRepositoryImpl({required ApiClient apiClient}) : _apiClient = apiClient;

  @override
  Future<List<MemoryEntry>> getMemories(int characterId) async {
    final response = await _apiClient.get('/v1/memories/$characterId');
    final data = response['data'] as Map<String, dynamic>? ?? response;
    final list = (data['memories'] ?? data) as List<dynamic>;
    return list
        .map((e) => MemoryEntry.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  @override
  Future<MemoryEntry> updateMemory(int characterId, String memoryId, {
    required String content,
    required String category,
  }) async {
    final response = await _apiClient.put(
      '/v1/memories/$characterId/$memoryId',
      body: {'content': content, 'category': category},
    );
    final data = response['data'] as Map<String, dynamic>? ?? response;
    return MemoryEntry.fromJson(data);
  }

  @override
  Future<bool> deleteMemory(int characterId, String memoryId) async {
    await _apiClient.delete('/v1/memories/$characterId/$memoryId');
    return true;
  }
}
