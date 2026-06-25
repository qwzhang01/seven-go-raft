import 'package:flutter/material.dart';
import '../data/repositories/character_repository.dart';
import '../models/character.dart';
import '../services/api_client.dart';

/// Character provider — manages character list, character details, status text
class CharacterProvider extends ChangeNotifier {
  final CharacterRepository _characterRepository;

  CharacterProvider({required CharacterRepository characterRepository})
      : _characterRepository = characterRepository;
  List<Character> _characters = [];
  List<Character> get characters => _characters;

  Character? _selectedCharacter;
  Character? get selectedCharacter => _selectedCharacter;

  Map<int, String> _statusTexts = {};
  Map<int, String> get statusTexts => _statusTexts;

  bool _isLoading = false;
  bool get isLoading => _isLoading;

  String? _errorMessage;
  String? get errorMessage => _errorMessage;

  /// Fetch all characters
  Future<void> fetchCharacters() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      _characters = await _characterRepository.listByScene('0');
    } on ApiException catch (e) {
      _errorMessage = e.message;
    } catch (e) {
      _errorMessage = e.toString();
    }

    _isLoading = false;
    notifyListeners();
  }

  /// Fetch character detail by ID
  Future<void> fetchDetail(int characterId) async {
    try {
      final character = await _characterRepository.getDetail(characterId);
      final index = _characters.indexWhere((c) => c.id == characterId);
      if (index >= 0) {
        _characters[index] = character;
      } else {
        _characters.add(character);
      }
      notifyListeners();
    } on ApiException catch (e) {
      _errorMessage = e.message;
      notifyListeners();
    }
  }

  /// Fetch character status text
  Future<void> fetchStatus(int characterId) async {
    try {
      final statusText = await _characterRepository.getStatus(characterId);
      _statusTexts[characterId] = statusText;
      notifyListeners();
    } on ApiException catch (e) {
      _errorMessage = e.message;
      notifyListeners();
    }
  }

  /// Get character by ID
  Character? getCharacterById(int id) {
    return _characters.where((c) => c.id == id).firstOrNull;
  }
}
