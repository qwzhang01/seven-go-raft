import 'package:flutter/material.dart';
import '../data/repositories/settings_repository.dart';
import '../services/api_client.dart';

/// Notification settings model
class NotificationSettings {
  final bool pushEnabled;
  final bool chatMessages;
  final bool subscriptionAlerts;
  final bool characterProactive;
  final bool relationUpdates;
  final bool marketing;
  final bool soundEnabled;
  final bool vibrationEnabled;
  final bool quietHoursEnabled;
  final String? quietHoursStart;
  final String? quietHoursEnd;

  const NotificationSettings({
    this.pushEnabled = true,
    this.chatMessages = true,
    this.subscriptionAlerts = true,
    this.characterProactive = true,
    this.relationUpdates = true,
    this.marketing = false,
    this.soundEnabled = true,
    this.vibrationEnabled = true,
    this.quietHoursEnabled = false,
    this.quietHoursStart,
    this.quietHoursEnd,
  });

  NotificationSettings copyWith({
    bool? pushEnabled,
    bool? chatMessages,
    bool? subscriptionAlerts,
    bool? characterProactive,
    bool? relationUpdates,
    bool? marketing,
    bool? soundEnabled,
    bool? vibrationEnabled,
    bool? quietHoursEnabled,
    String? quietHoursStart,
    String? quietHoursEnd,
  }) {
    return NotificationSettings(
      pushEnabled: pushEnabled ?? this.pushEnabled,
      chatMessages: chatMessages ?? this.chatMessages,
      subscriptionAlerts: subscriptionAlerts ?? this.subscriptionAlerts,
      characterProactive: characterProactive ?? this.characterProactive,
      relationUpdates: relationUpdates ?? this.relationUpdates,
      marketing: marketing ?? this.marketing,
      soundEnabled: soundEnabled ?? this.soundEnabled,
      vibrationEnabled: vibrationEnabled ?? this.vibrationEnabled,
      quietHoursEnabled: quietHoursEnabled ?? this.quietHoursEnabled,
      quietHoursStart: quietHoursStart ?? this.quietHoursStart,
      quietHoursEnd: quietHoursEnd ?? this.quietHoursEnd,
    );
  }
}

/// Privacy settings model
class PrivacySettings {
  final bool dataCollection;
  final bool personalizedRecommendation;

  const PrivacySettings({
    this.dataCollection = true,
    this.personalizedRecommendation = true,
  });

  PrivacySettings copyWith({
    bool? dataCollection,
    bool? personalizedRecommendation,
  }) {
    return PrivacySettings(
      dataCollection: dataCollection ?? this.dataCollection,
      personalizedRecommendation: personalizedRecommendation ?? this.personalizedRecommendation,
    );
  }
}

/// Settings provider — manages notification and privacy settings
class SettingsProvider extends ChangeNotifier {
  final SettingsRepository _settingsRepository;

  SettingsProvider({required SettingsRepository settingsRepository})
      : _settingsRepository = settingsRepository;
  NotificationSettings _notifications = const NotificationSettings();
  NotificationSettings get notifications => _notifications;

  PrivacySettings _privacy = const PrivacySettings();
  PrivacySettings get privacy => _privacy;

  bool _isLoading = false;
  bool get isLoading => _isLoading;

  String? _errorMessage;
  String? get errorMessage => _errorMessage;

  /// Fetch all settings
  Future<void> fetchSettings() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final result = await _settingsRepository.getSettings();
      _notifications = result.notifications;
      _privacy = result.privacy;
    } on ApiException catch (e) {
      _errorMessage = e.message;
    } catch (e) {
      _errorMessage = e.toString();
    }

    _isLoading = false;
    notifyListeners();
  }

  /// Update notification settings
  Future<bool> updateNotifications(NotificationSettings settings) async {
    _isLoading = true;
    notifyListeners();

    try {
      final result = await _settingsRepository.updateNotifications(settings);
      _notifications = result;
      _isLoading = false;
      notifyListeners();
      return true;
    } on ApiException catch (e) {
      _errorMessage = e.message;
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  /// Update privacy settings
  Future<bool> updatePrivacy(PrivacySettings settings) async {
    _isLoading = true;
    notifyListeners();

    try {
      final result = await _settingsRepository.updatePrivacy(settings);
      _privacy = result;
      _isLoading = false;
      notifyListeners();
      return true;
    } on ApiException catch (e) {
      _errorMessage = e.message;
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

}
