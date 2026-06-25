import 'package:flutter/material.dart';
import '../data/repositories/subscription_repository.dart';
import '../models/subscription_tier.dart';
import '../services/api_client.dart';

/// Subscription status
class SubscriptionStatus {
  final SubscriptionTier tier;
  final DateTime? expiresAt;
  final bool isAutoRenew;
  final String? paymentMethod;

  const SubscriptionStatus({
    this.tier = SubscriptionTier.free,
    this.expiresAt,
    this.isAutoRenew = false,
    this.paymentMethod,
  });

  bool get isActive => tier != SubscriptionTier.free;

  SubscriptionStatus copyWith({
    SubscriptionTier? tier,
    DateTime? expiresAt,
    bool? isAutoRenew,
    String? paymentMethod,
  }) {
    return SubscriptionStatus(
      tier: tier ?? this.tier,
      expiresAt: expiresAt ?? this.expiresAt,
      isAutoRenew: isAutoRenew ?? this.isAutoRenew,
      paymentMethod: paymentMethod ?? this.paymentMethod,
    );
  }
}

/// Subscription provider — manages subscription status, plans, payment flow
class SubscriptionProvider extends ChangeNotifier {
  final SubscriptionRepository _subscriptionRepository;

  SubscriptionProvider({required SubscriptionRepository subscriptionRepository})
      : _subscriptionRepository = subscriptionRepository;
  SubscriptionStatus _status = const SubscriptionStatus();
  SubscriptionStatus get status => _status;

  List<SubscriptionPlanModel> _plans = [];
  List<SubscriptionPlanModel> get plans => _plans;

  bool _isLoading = false;
  bool get isLoading => _isLoading;

  String? _errorMessage;
  String? get errorMessage => _errorMessage;

  /// Fetch subscription status
  Future<void> fetchStatus() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      _status = await _subscriptionRepository.getStatus();
    } on ApiException catch (e) {
      _errorMessage = e.message;
    } catch (e) {
      _errorMessage = e.toString();
    }

    _isLoading = false;
    notifyListeners();
  }

  /// Fetch available plans from backend
  Future<void> fetchPlans() async {
    try {
      _plans = await _subscriptionRepository.getPlans();
      notifyListeners();
    } on ApiException catch (e) {
      _errorMessage = e.message;
    } catch (e) {
      _errorMessage = e.toString();
    }
  }

  /// Create an order
  Future<String?> createOrder(SubscriptionTier planType, String paymentMethod) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final orderId = await _subscriptionRepository.createOrder(planType, paymentMethod);
      _isLoading = false;
      notifyListeners();
      return orderId;
    } on ApiException catch (e) {
      _errorMessage = e.message;
      _isLoading = false;
      notifyListeners();
      return null;
    }
  }

  /// Cancel subscription
  Future<bool> cancelSubscription() async {
    try {
      final success = await _subscriptionRepository.cancelSubscription();
      if (success) {
        _status = _status.copyWith(
          tier: SubscriptionTier.free,
          isAutoRenew: false,
        );
      }
      notifyListeners();
      return success;
    } on ApiException catch (e) {
      _errorMessage = e.message;
      notifyListeners();
      return false;
    }
  }
}
