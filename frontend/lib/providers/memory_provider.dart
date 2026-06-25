import 'package:flutter/material.dart';
import '../data/repositories/memory_repository.dart';
import '../models/memory.dart';
import '../services/api_client.dart';

/// 记忆 Provider — 管理角色对用户的记忆
class MemoryProvider extends ChangeNotifier {
  final MemoryRepository _memoryRepository;

  MemoryProvider({required MemoryRepository memoryRepository})
      : _memoryRepository = memoryRepository;

  List<MemoryEntry> _memories = [];
  List<MemoryEntry> get memories => _memories;

  bool _isLoading = false;
  bool get isLoading => _isLoading;

  String? _errorMessage;
  String? get errorMessage => _errorMessage;

  /// 获取角色的记忆
  Future<void> fetchMemories(int characterId) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      _memories = await _memoryRepository.getMemories(characterId);
    } on ApiException catch (e) {
      _errorMessage = e.message;
    } catch (e) {
      _errorMessage = e.toString();
    }

    _isLoading = false;
    notifyListeners();
  }

  /// 更新记忆条目
  Future<MemoryEntry?> updateMemory(int characterId, String memoryId, {
    required String content,
    required String category,
  }) async {
    _errorMessage = null;
    notifyListeners();

    try {
      final updated = await _memoryRepository.updateMemory(
        characterId, memoryId,
        content: content, category: category,
      );
      final index = _memories.indexWhere((m) => m.id == memoryId);
      if (index >= 0) {
        _memories[index] = updated;
      } else {
        _memories.add(updated);
      }
      notifyListeners();
      return updated;
    } on ApiException catch (e) {
      _errorMessage = e.message;
      notifyListeners();
      return null;
    }
  }

  /// 删除记忆条目
  Future<bool> deleteMemory(int characterId, String memoryId) async {
    try {
      final success = await _memoryRepository.deleteMemory(characterId, memoryId);
      if (success) {
        _memories.removeWhere((m) => m.id == memoryId);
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
