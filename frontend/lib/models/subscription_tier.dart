/// 月下 · 订阅套餐模型
///
/// SubscriptionTier 枚举保留用于标识套餐等级。
/// 套餐详细数据（价格、功能列表等）从后端 GET /v1/subscriptions/plans 获取。
library;

/// 订阅套餐等级
enum SubscriptionTier {
  free('free'),
  monthly('monthly'),
  quarterly('quarterly');

  const SubscriptionTier(this.id);

  /// 套餐标识（与后端接口一致）
  final String id;
}

/// 套餐详情模型 — 对应后端 SubscriptionPlanVO
class SubscriptionPlanModel {
  final String id;
  final String displayName;
  final int priceInCents;
  final String priceDisplay;
  final String monthlyPriceDisplay;
  final List<String> features;
  final bool isPopular;

  const SubscriptionPlanModel({
    required this.id,
    required this.displayName,
    required this.priceInCents,
    required this.priceDisplay,
    required this.monthlyPriceDisplay,
    required this.features,
    this.isPopular = false,
  });

  /// 对应的 SubscriptionTier
  SubscriptionTier get tier => SubscriptionTier.values.firstWhere(
        (e) => e.id == id,
        orElse: () => SubscriptionTier.free,
      );

  factory SubscriptionPlanModel.fromJson(Map<String, dynamic> json) {
    return SubscriptionPlanModel(
      id: json['id'] as String? ?? '',
      displayName: json['displayName'] as String? ?? '',
      priceInCents: (json['priceInCents'] as num?)?.toInt() ?? 0,
      priceDisplay: json['priceDisplay'] as String? ?? '',
      monthlyPriceDisplay: json['monthlyPriceDisplay'] as String? ?? '',
      features: (json['features'] as List<dynamic>?)
              ?.map((e) => e as String)
              .toList() ??
          [],
      isPopular: json['isPopular'] as bool? ?? false,
    );
  }
}
