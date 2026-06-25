import '../../services/api_client.dart';
import '../../providers/settings_provider.dart';

/// Settings repository interface
abstract class SettingsRepository {
  Future<({NotificationSettings notifications, PrivacySettings privacy})> getSettings();
  Future<NotificationSettings> updateNotifications(NotificationSettings settings);
  Future<PrivacySettings> updatePrivacy(PrivacySettings settings);
}

/// Settings repository implementation — delegates to ApiClient
class SettingsRepositoryImpl implements SettingsRepository {
  final ApiClient _apiClient;

  SettingsRepositoryImpl({required ApiClient apiClient}) : _apiClient = apiClient;

  @override
  Future<({NotificationSettings notifications, PrivacySettings privacy})> getSettings() async {
    final response = await _apiClient.get('/v1/settings');
    final data = response['data'] as Map<String, dynamic>? ?? response;
    final notifications = _parseNotificationSettings(
      (data['notifications'] as Map<String, dynamic>?) ?? {},
    );
    final privacy = _parsePrivacySettings(
      (data['privacy'] as Map<String, dynamic>?) ?? {},
    );
    return (notifications: notifications, privacy: privacy);
  }

  @override
  Future<NotificationSettings> updateNotifications(NotificationSettings settings) async {
    await _apiClient.put('/v1/settings/notifications', body: {
      'pushEnabled': settings.pushEnabled,
      'newMessage': settings.chatMessages,
      'subscriptionAlerts': settings.subscriptionAlerts,
      'characterProactive': settings.characterProactive,
      'relationshipUpdate': settings.relationUpdates,
      'marketing': settings.marketing,
      'soundEnabled': settings.soundEnabled,
      'vibrationEnabled': settings.vibrationEnabled,
      'quietHoursEnabled': settings.quietHoursEnabled,
      'quietHoursStart': settings.quietHoursStart,
      'quietHoursEnd': settings.quietHoursEnd,
    });
    return settings;
  }

  @override
  Future<PrivacySettings> updatePrivacy(PrivacySettings settings) async {
    await _apiClient.put('/v1/settings/privacy', body: {
      'dataCollection': settings.dataCollection,
      'personalizedRecommendation': settings.personalizedRecommendation,
    });
    return settings;
  }

  NotificationSettings _parseNotificationSettings(Map<String, dynamic> json) {
    return NotificationSettings(
      pushEnabled: json['pushEnabled'] as bool? ?? true,
      chatMessages: json['newMessage'] as bool? ?? true,
      subscriptionAlerts: json['subscriptionAlerts'] as bool? ?? true,
      characterProactive: json['characterProactive'] as bool? ?? true,
      relationUpdates: json['relationshipUpdate'] as bool? ?? true,
      marketing: json['marketing'] as bool? ?? false,
      soundEnabled: json['soundEnabled'] as bool? ?? true,
      vibrationEnabled: json['vibrationEnabled'] as bool? ?? true,
      quietHoursEnabled: json['quietHoursEnabled'] as bool? ?? false,
      quietHoursStart: json['quietHoursStart'] as String?,
      quietHoursEnd: json['quietHoursEnd'] as String?,
    );
  }

  PrivacySettings _parsePrivacySettings(Map<String, dynamic> json) {
    return PrivacySettings(
      dataCollection: json['dataCollection'] as bool? ?? true,
      personalizedRecommendation: json['personalizedRecommendation'] as bool? ?? true,
    );
  }
}
