import 'package:flutter/material.dart';
import '../data/repositories/user_repository.dart';
import '../models/subscription_tier.dart';
import '../services/api_client.dart';

/// User profile model — 与后端 GET /users/me 出参对齐
class UserProfile {
  final String id;
  final String nickname;
  final String? avatarUrl;
  final String? gender;
  final String? birthday;
  final String? bio;
  final String? phone;
  final bool hasPassword;
  final SubscriptionTier subscriptionTier;
  final DateTime? subscriptionExpiresAt;
  final int relationCount;
  final MessageQuota messageQuota;
  final DateTime? createdAt;

  const UserProfile({
    required this.id,
    this.nickname = '',
    this.avatarUrl,
    this.gender,
    this.birthday,
    this.bio,
    this.phone,
    this.hasPassword = false,
    this.subscriptionTier = SubscriptionTier.free,
    this.subscriptionExpiresAt,
    this.relationCount = 0,
    this.messageQuota = const MessageQuota(),
    this.createdAt,
  });

  int get messagesRemaining => messageQuota.dailyLimit - messageQuota.dailyUsed;

  UserProfile copyWith({
    String? nickname,
    String? avatarUrl,
    String? gender,
    String? birthday,
    String? bio,
    String? phone,
    bool? hasPassword,
    SubscriptionTier? subscriptionTier,
    DateTime? subscriptionExpiresAt,
    int? relationCount,
    MessageQuota? messageQuota,
    DateTime? createdAt,
  }) {
    return UserProfile(
      id: id,
      nickname: nickname ?? this.nickname,
      avatarUrl: avatarUrl ?? this.avatarUrl,
      gender: gender ?? this.gender,
      birthday: birthday ?? this.birthday,
      bio: bio ?? this.bio,
      phone: phone ?? this.phone,
      hasPassword: hasPassword ?? this.hasPassword,
      subscriptionTier: subscriptionTier ?? this.subscriptionTier,
      subscriptionExpiresAt: subscriptionExpiresAt ?? this.subscriptionExpiresAt,
      relationCount: relationCount ?? this.relationCount,
      messageQuota: messageQuota ?? this.messageQuota,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  factory UserProfile.fromJson(Map<String, dynamic> json) {
    return UserProfile(
      id: json['id'].toString(),
      nickname: json['nickname'] as String? ?? '',
      avatarUrl: json['avatar'] as String?,
      gender: json['gender'] as String?,
      birthday: json['birthday'] as String?,
      bio: json['bio'] as String?,
      phone: json['phone'] as String?,
      hasPassword: json['hasPassword'] as bool? ?? false,
      subscriptionTier: SubscriptionTier.values.firstWhere(
        (e) => e.name == json['subscriptionTier'],
        orElse: () => SubscriptionTier.free,
      ),
      subscriptionExpiresAt: json['subscriptionExpiresAt'] != null
          ? DateTime.tryParse(json['subscriptionExpiresAt'] as String)
          : null,
      relationCount: json['relationCount'] as int? ?? 0,
      messageQuota: json['messageQuota'] != null
          ? MessageQuota.fromJson(json['messageQuota'] as Map<String, dynamic>)
          : const MessageQuota(),
      createdAt: json['createdAt'] != null
          ? DateTime.tryParse(json['createdAt'] as String)
          : null,
    );
  }
}

/// 消息配额模型 — 对应后端 messageQuota 字段
class MessageQuota {
  final int dailyLimit;
  final int dailyUsed;
  final bool unlimited;

  const MessageQuota({
    this.dailyLimit = 30,
    this.dailyUsed = 0,
    this.unlimited = false,
  });

  factory MessageQuota.fromJson(Map<String, dynamic> json) {
    return MessageQuota(
      dailyLimit: json['dailyLimit'] as int? ?? 30,
      dailyUsed: json['dailyUsed'] as int? ?? 0,
      unlimited: json['unlimited'] as bool? ?? false,
    );
  }
}

/// User provider — manages user profile, subscription status, message quota
class UserProvider extends ChangeNotifier {
  final UserRepository _userRepository;

  UserProvider({required UserRepository userRepository})
      : _userRepository = userRepository;
  UserProfile? _profile;
  UserProfile? get profile => _profile;

  bool _isLoading = false;
  bool get isLoading => _isLoading;

  String? _errorMessage;
  String? get errorMessage => _errorMessage;

  /// Fetch user profile
  Future<void> fetchProfile() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      _profile = await _userRepository.getProfile();
    } on ApiException catch (e) {
      _errorMessage = e.message;
    } catch (e) {
      _errorMessage = e.toString();
    }

    _isLoading = false;
    notifyListeners();
  }

  /// Update user profile
  Future<bool> updateProfile({
    String? nickname,
    String? bio,
    String? gender,
    String? birthday,
  }) async {
    _isLoading = true;
    notifyListeners();

    try {
      _profile = await _userRepository.updateProfile(
        nickname: nickname,
        bio: bio,
        gender: gender,
        birthday: birthday,
      );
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

  /// Upload avatar
  Future<bool> uploadAvatar(String filePath) async {
    try {
      final avatarUrl = await _userRepository.uploadAvatar(filePath);
      if (_profile != null && avatarUrl != null) {
        _profile = _profile!.copyWith(avatarUrl: avatarUrl);
        notifyListeners();
      }
      return avatarUrl != null;
    } on ApiException catch (e) {
      _errorMessage = e.message;
      notifyListeners();
      return false;
    }
  }

  /// 检查用户是否已设置密码
  bool get hasPassword => _profile?.hasPassword ?? false;

  /// 获取订阅到期时间
  DateTime? get subscriptionExpiresAt => _profile?.subscriptionExpiresAt;

  /// 获取关系数量
  int get relationCount => _profile?.relationCount ?? 0;

  /// 获取消息配额
  MessageQuota? get messageQuota => _profile?.messageQuota;

  /// 获取消息剩余数
  int get messagesRemaining => _profile?.messagesRemaining ?? 0;
}
