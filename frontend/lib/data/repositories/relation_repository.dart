import '../../services/api_client.dart';
import '../../models/relation.dart';

/// 关系 Repository 接口
abstract class RelationRepository {
  /// 建立关系 — POST /relations
  Future<Relation> establish(int characterId, {String? customNickname});

  /// 获取我的关系列表 — GET /relations
  Future<List<Relation>> listRelations();

  /// 获取关系详情 — GET /relations/:characterId
  Future<Relation> getDetail(int characterId);

  /// 删除关系 — DELETE /relations/:characterId
  Future<bool> delete(int characterId);
}

/// 关系 Repository 实现
class RelationRepositoryImpl implements RelationRepository {
  final ApiClient _apiClient;

  RelationRepositoryImpl({required ApiClient apiClient}) : _apiClient = apiClient;

  @override
  Future<Relation> establish(int characterId, {String? customNickname}) async {
    final body = <String, dynamic>{
      'characterId': characterId,
    };
    if (customNickname != null) body['customNickname'] = customNickname;

    final response = await _apiClient.post('/v1/relations', body: body);
    final data = response['data'] as Map<String, dynamic>? ?? response;
    return Relation.fromJson(data);
  }

  @override
  Future<List<Relation>> listRelations() async {
    final response = await _apiClient.get('/v1/relations');
    final data = response['data'] as Map<String, dynamic>? ?? response;
    final list = (data['relations'] ?? data['items'] ?? data) as List<dynamic>;
    return list.map((e) => Relation.fromJson(e as Map<String, dynamic>)).toList();
  }

  @override
  Future<Relation> getDetail(int characterId) async {
    final response = await _apiClient.get('/v1/relations/$characterId');
    final data = response['data'] as Map<String, dynamic>? ?? response;
    return Relation.fromJson(data);
  }

  @override
  Future<bool> delete(int characterId) async {
    await _apiClient.delete('/v1/relations/$characterId');
    return true;
  }
}
