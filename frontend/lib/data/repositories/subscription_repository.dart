import '../../services/api_client.dart';
import '../../models/subscription_tier.dart';
import '../../providers/subscription_provider.dart';

/// Subscription repository interface
abstract class SubscriptionRepository {
  Future<SubscriptionStatus> getStatus();
  Future<String?> createOrder(SubscriptionTier planType, String paymentMethod);
  Future<bool> cancelSubscription();
  Future<List<SubscriptionPlanModel>> getPlans();
}

/// Subscription repository implementation — delegates to ApiClient
class SubscriptionRepositoryImpl implements SubscriptionRepository {
  final ApiClient _apiClient;

  SubscriptionRepositoryImpl({required ApiClient apiClient}) : _apiClient = apiClient;

  @override
  Future<SubscriptionStatus> getStatus() async {
    final response = await _apiClient.get('/v1/subscriptions/status');
    final data = response['data'] as Map<String, dynamic>? ?? response;
    return SubscriptionStatus(
      tier: SubscriptionTier.values.firstWhere(
        (e) => e.id == data['tier'],
        orElse: () => SubscriptionTier.free,
      ),
      expiresAt: data['expiresAt'] != null
          ? DateTime.tryParse(data['expiresAt'] as String)
          : null,
      isAutoRenew: data['isAutoRenew'] as bool? ?? false,
      paymentMethod: data['paymentMethod'] as String?,
    );
  }

  @override
  Future<String?> createOrder(SubscriptionTier planType, String paymentMethod) async {
    final response = await _apiClient.post('/v1/subscriptions/orders', body: {
      'planType': planType.id,
      'paymentMethod': paymentMethod,
    });
    final data = response['data'] as Map<String, dynamic>? ?? response;
    return data['orderId'] as String?;
  }

  @override
  Future<bool> cancelSubscription() async {
    await _apiClient.delete('/v1/subscriptions');
    return true;
  }

  @override
  Future<List<SubscriptionPlanModel>> getPlans() async {
    final response = await _apiClient.get('/v1/subscriptions/plans');
    final data = response['data'] as List<dynamic>? ?? [];
    return data
        .map((e) => SubscriptionPlanModel.fromJson(e as Map<String, dynamic>))
        .toList();
  }
}
