import 'package:flutter/material.dart';
import '../data/repositories/relation_repository.dart';
import '../models/relation.dart';
import '../services/api_client.dart';

/// 关系 Provider — 管理用户与角色的关系
class RelationProvider extends ChangeNotifier {
  final RelationRepository _relationRepository;

  RelationProvider({required RelationRepository relationRepository})
      : _relationRepository = relationRepository;

  List<Relation> _relations = [];
  List<Relation> get relations => _relations;

  bool _isLoading = false;
  bool get isLoading => _isLoading;

  String? _errorMessage;
  String? get errorMessage => _errorMessage;

  /// 获取我的关系列表
  Future<void> fetchRelations() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      _relations = await _relationRepository.listRelations();
    } on ApiException catch (e) {
      _errorMessage = e.message;
    } catch (e) {
      _errorMessage = e.toString();
    }

    _isLoading = false;
    notifyListeners();
  }

  /// 建立关系
  Future<Relation?> establish(int characterId, {String? customNickname}) async {
    _errorMessage = null;
    notifyListeners();

    try {
      final relation = await _relationRepository.establish(characterId, customNickname: customNickname);
      _relations.insert(0, relation);
      notifyListeners();
      return relation;
    } on ApiException catch (e) {
      _errorMessage = e.message;
      notifyListeners();
      return null;
    }
  }

  /// 获取关系详情
  Future<Relation?> getDetail(int characterId) async {
    try {
      return await _relationRepository.getDetail(characterId);
    } on ApiException catch (e) {
      _errorMessage = e.message;
      notifyListeners();
      return null;
    }
  }

  /// 删除关系
  Future<bool> delete(int characterId) async {
    try {
      final success = await _relationRepository.delete(characterId);
      if (success) {
        _relations.removeWhere((r) => r.characterId == characterId);
        notifyListeners();
      }
      return success;
    } on ApiException catch (e) {
      _errorMessage = e.message;
      notifyListeners();
      return false;
    }
  }
}
