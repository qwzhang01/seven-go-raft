import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/subscription_tier.dart';
import '../providers/subscription_provider.dart';
import '../theme/colors.dart';
import '../theme/spacing.dart';
import '../theme/typography.dart';
import '../widgets/yue_card.dart';
import '../widgets/yue_primary_button.dart';
import '../widgets/yue_bottom_sheet.dart';
import '../widgets/yue_sub_page_app_bar.dart';

/// 月下 · 订阅会员页
class SubscriptionPage extends StatefulWidget {
  const SubscriptionPage({super.key});

  @override
  State<SubscriptionPage> createState() => _SubscriptionPageState();
}

class _SubscriptionPageState extends State<SubscriptionPage> {
  SubscriptionTier _selectedTier = SubscriptionTier.monthly;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final subProvider = context.read<SubscriptionProvider>();
      subProvider.fetchStatus();
      if (subProvider.plans.isEmpty) {
        subProvider.fetchPlans();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: YueColors.background,
      appBar: const YueSubPageAppBar(title: '订阅会员'),
      body: ListView(
        padding: const EdgeInsets.all(YueSpacing.lg),
        children: [
          // ── 会员权益介绍 ──
          Container(
            padding: const EdgeInsets.all(YueSpacing.xl),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  YueColors.primary,
                  YueColors.primaryLight,
                ],
              ),
              borderRadius: BorderRadius.circular(YueRadius.lg),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(Icons.workspace_premium,
                        color: YueColors.accent, size: 28),
                    const SizedBox(width: YueSpacing.sm),
                    Text('月下会员',
                        style: YueTypography.h2.copyWith(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                        )),
                  ],
                ),
                const SizedBox(height: YueSpacing.md),
                Text('解锁无限情感旅程',
                    style: YueTypography.caption.copyWith(
                      color: Colors.white.withOpacity(0.8),
                    )),
                const SizedBox(height: YueSpacing.lg),
                _benefitRow(Icons.chat_bubble_outline, '无限消息畅聊'),
                const SizedBox(height: YueSpacing.sm),
                _benefitRow(Icons.auto_awesome, '高质量AI模型'),
                const SizedBox(height: YueSpacing.sm),
                _benefitRow(Icons.favorite_outline, '专属角色内容'),
                const SizedBox(height: YueSpacing.sm),
                _benefitRow(Icons.speed, '优先响应速度'),
              ],
            ),
          ),

          const SizedBox(height: YueSpacing.xl),

          // ── 套餐选择 ──
          Text('选择套餐',
              style: YueTypography.caption.copyWith(
                color: YueColors.textSecondary,
                fontWeight: FontWeight.w600,
              )),
          const SizedBox(height: YueSpacing.sm),

          // 动态渲染套餐列表（数据来自后端）
          Consumer<SubscriptionProvider>(
            builder: (context, subProvider, _) {
              if (subProvider.plans.isEmpty) {
                return const Center(
                  child: Padding(
                    padding: EdgeInsets.all(YueSpacing.xl),
                    child: CircularProgressIndicator(),
                  ),
                );
              }
              return Column(
                children: subProvider.plans.map((plan) => Padding(
                  padding: const EdgeInsets.only(bottom: YueSpacing.sm),
                  child: _planCard(
                    tier: plan.tier,
                    title: plan.displayName,
                    price: plan.priceDisplay.split('/').first,
                    priceUnit: plan.priceDisplay.contains('/') 
                        ? '/${plan.priceDisplay.split('/').last}'
                        : '',
                    subtitle: plan.features.join(' · '),
                    badge: plan.isPopular ? '推荐' : null,
                  ),
                )).toList(),
              );
            },
          ),
          const SizedBox(height: YueSpacing.xl),

          // ── 当前状态 ──
          Consumer<SubscriptionProvider>(
            builder: (context, subProvider, _) {
              final isActive = subProvider.status.isActive;
              return YueCard(
                padding: const EdgeInsets.all(YueSpacing.lg),
                child: Row(
                  children: [
                    Icon(Icons.info_outline, color: YueColors.textSecondary, size: 18),
                    const SizedBox(width: YueSpacing.sm),
                    Expanded(
                      child: Text(
                        isActive
                            ? '当前已是会员，享受无限界聊。'
                            : '当前为体验版，每日消息数量有限。升级后享受无限界聊。',
                        style: YueTypography.small.copyWith(
                          color: YueColors.textSecondary,
                        ),
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
          const SizedBox(height: YueSpacing.xl),

          // ── 订阅按钮 ──
          Consumer<SubscriptionProvider>(
            builder: (context, subProvider, _) {
              if (subProvider.plans.isEmpty) {
                return const SizedBox.shrink();
              }
              final selectedPlan = subProvider.plans.firstWhere(
                (p) => p.tier == _selectedTier,
                orElse: () => subProvider.plans.first,
              );
              return YuePrimaryButton(
                text: '立即订阅',
                onPressed: _subscribe,
                icon: Text(
                  selectedPlan.priceDisplay,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              );
            },
          ),

          const SizedBox(height: YueSpacing.md),

          // ── 自动续费说明 ──
          Center(
            child: Text(
              '订阅将自动续费，可随时在设置中取消',
              style: YueTypography.small.copyWith(color: YueColors.textTertiary),
            ),
          ),

          const SizedBox(height: YueSpacing.xxxl),
        ],
      ),
    );
  }

  Widget _benefitRow(IconData icon, String text) {
    return Row(
      children: [
        Icon(icon, color: YueColors.accent, size: 18),
        const SizedBox(width: YueSpacing.sm),
        Text(text,
            style: YueTypography.caption.copyWith(
              color: Colors.white.withOpacity(0.9),
            )),
      ],
    );
  }

  Widget _planCard({
    required SubscriptionTier tier,
    required String title,
    required String price,
    required String priceUnit,
    required String subtitle,
    String? badge,
  }) {
    final isSelected = _selectedTier == tier;
    return GestureDetector(
      onTap: () => setState(() => _selectedTier = tier),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.all(YueSpacing.lg),
        decoration: BoxDecoration(
          color: YueColors.surface,
          borderRadius: BorderRadius.circular(YueRadius.md),
          border: Border.all(
            color: isSelected ? YueColors.accent : YueColors.divider,
            width: isSelected ? 2 : 1,
          ),
          boxShadow: isSelected
              ? [
                  BoxShadow(
                    color: YueColors.accent.withOpacity(0.15),
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  ),
                ]
              : null,
        ),
        child: Row(
          children: [
            // 选中指示器
            Container(
              width: 22,
              height: 22,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: isSelected ? YueColors.accent : Colors.transparent,
                border: Border.all(
                  color: isSelected ? YueColors.accent : YueColors.divider,
                  width: 2,
                ),
              ),
              child: isSelected
                  ? const Icon(Icons.check, color: Colors.white, size: 14)
                  : null,
            ),
            const SizedBox(width: YueSpacing.md),

            // 套餐信息
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(title,
                          style: const TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w600,
                            color: YueColors.textPrimary,
                          )),
                      if (badge != null) ...[
                        const SizedBox(width: YueSpacing.sm),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 2),
                          decoration: BoxDecoration(
                            color: YueColors.accent,
                            borderRadius: BorderRadius.circular(YueRadius.full),
                          ),
                          child: Text(badge,
                              style: const TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                                color: Colors.white,
                              )),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(subtitle, style: YueTypography.small),
                ],
              ),
            ),

            // 价格
            RichText(
              text: TextSpan(
                children: [
                  TextSpan(
                    text: price,
                    style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                      color: isSelected ? YueColors.accent : YueColors.textPrimary,
                    ),
                  ),
                  TextSpan(
                    text: priceUnit,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                      color: isSelected
                          ? YueColors.accent.withOpacity(0.7)
                          : YueColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _subscribe() {
    final subProvider = context.read<SubscriptionProvider>();
    if (subProvider.plans.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('套餐数据加载中，请稍后重试'),
          backgroundColor: YueColors.danger,
        ),
      );
      return;
    }
    final plan = subProvider.plans.firstWhere(
      (p) => p.tier == _selectedTier,
      orElse: () => subProvider.plans.first,
    );

    showYueBottomSheet(
      context: context,
      builder: (_) => Column(
        mainAxisSize: MainAxisSize.min,
        children: [
            Text('确订订阅', style: YueTypography.h2),
            const SizedBox(height: YueSpacing.md),
            Text(
'${plan.displayName} · ${plan.priceDisplay}',
              style: const TextStyle(
                fontSize: 28,
                fontWeight: FontWeight.bold,
                color: YueColors.accent,
              ),
            ),
            const SizedBox(height: YueSpacing.lg),
            _paymentOption(Icons.wechat_outlined, '微信支付', true),
            const SizedBox(height: YueSpacing.sm),
            _paymentOption(Icons.account_balance_wallet_outlined, '支付宝', false),
            const SizedBox(height: YueSpacing.xl),
            YuePrimaryButtonSmall(
              text: '确认支付',
              onPressed: () async {
                Navigator.pop(context);
                final orderId = await context.read<SubscriptionProvider>()
                    .createOrder(_selectedTier, 'wechat');
                if (!mounted) return;
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(orderId != null
                        ? '已订阅${plan.displayName}（订单：$orderId）'
                        : '订单创建失败，请重试'),
                    backgroundColor: orderId != null ? YueColors.accent : YueColors.danger,
                  ),
                );
              },
            ),
            const SizedBox(height: YueSpacing.xxxl),
        ],
      ),
    );
  }
  Widget _paymentOption(IconData icon, String label, bool isSelected) {
    return YueCard(
      padding: const EdgeInsets.all(YueSpacing.md),
      showBorder: true,
      color: isSelected ? YueColors.primaryLight : YueColors.background,
      child: Row(
        children: [
          Icon(icon, color: isSelected ? YueColors.primary : YueColors.textSecondary, size: 24),
          const SizedBox(width: YueSpacing.md),
          Text(label,
              style: TextStyle(
                fontSize: 16,
                color: isSelected ? YueColors.primary : YueColors.textPrimary,
                fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
              )),
          const Spacer(),
          if (isSelected)
            Icon(Icons.check_circle, color: YueColors.primary, size: 20),
        ],
      ),
    );
  }
}
