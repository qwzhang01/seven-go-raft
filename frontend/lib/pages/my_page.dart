import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../models/subscription_tier.dart';
import '../providers/subscription_provider.dart';
import '../providers/user_provider.dart';
import '../theme/colors.dart';
import '../theme/spacing.dart';
import '../theme/typography.dart';
import '../widgets/section_header.dart';
import '../widgets/settings_tile.dart';

/// 月下 · 我的 — 个人中心
/// 会员状态 / 付费升级 / 设置
class MyPage extends StatefulWidget {
  const MyPage({super.key});

  @override
  State<MyPage> createState() => _MyPageState();
}

class _MyPageState extends State<MyPage> {
  @override
  void initState() {
    super.initState();
    // 从后端加载用户资料和订阅状态
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final userProvider = context.read<UserProvider>();
      final subProvider = context.read<SubscriptionProvider>();
      if (userProvider.profile == null) {
        userProvider.fetchProfile();
      }
      if (!subProvider.status.isActive) {
        subProvider.fetchStatus();
      }
      // Load plans from backend
      if (subProvider.plans.isEmpty) {
        subProvider.fetchPlans();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final userProvider = context.watch<UserProvider>();
    final subProvider = context.watch<SubscriptionProvider>();
    final profile = userProvider.profile;
    final currentTier = subProvider.status.isActive == true
        ? subProvider.status.tier
        : SubscriptionTier.free;

    return ListView(
        padding: EdgeInsets.only(
          top: MediaQuery.of(context).padding.top + YueSpacing.md,
          bottom: YueSpacing.xxxl,
        ),
        children: [
          // ── 用户头像 + 昵称 + ID ──
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: YueSpacing.lg),
            child: GestureDetector(
              onTap: _navigateToEditProfile,
              behavior: HitTestBehavior.opaque,
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 28,
                    backgroundColor: YueColors.surfaceWarm,
                    child: const Icon(Icons.person,
                        color: YueColors.textSecondary, size: 32),
                  ),
                  const SizedBox(width: YueSpacing.lg),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(profile?.nickname ?? '未登录',
                          style: const TextStyle(                            fontSize: 18,
                            fontWeight: FontWeight.w600,
                            color: YueColors.textPrimary,
                          )),
                      const SizedBox(height: 4),
                      Text('编辑资料 →',
                          style: YueTypography.caption.copyWith(
                            color: YueColors.accent,
                          )),
                    ],
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: YueSpacing.xl),

          // ── 账户 ──
              YueSectionHeader(title: '账户'),
          YueSettingsTile(
            icon: Icons.diamond_outlined,
            iconColor: YueColors.accent,
            title: '我的会员',
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  _tierName(currentTier),
                  style: YueTypography.caption.copyWith(
                    color: currentTier != SubscriptionTier.free
                        ? YueColors.accent
                        : YueColors.textSecondary,
                  ),
                ),
                const SizedBox(width: YueSpacing.xs),
                const Icon(Icons.chevron_right,
                    color: YueColors.textTertiary, size: 20),
              ],
            ),
            onTap: () {
              context.push('/home/my/settings/subscription');
            },
          ),

          const SizedBox(height: YueSpacing.md),

          // 动态渲染升级套餐卡片（数据来自后端）
          ...subProvider.plans.map((plan) {
            final priceNum = plan.priceDisplay.split('/').first.replaceAll('¥', '');
            final priceUnit = plan.priceDisplay.contains('/') 
                ? '/${plan.priceDisplay.split('/').last}'
                : '';
            return Padding(
              padding: const EdgeInsets.only(bottom: YueSpacing.sm),
              child: _upgradeCard(
                title: '升级${plan.displayName}',
                bigPrice: priceNum,
                priceUnit: priceUnit,
                subtitle: plan.features.join(' · '),
                onTap: () {
                  context.push('/home/my/settings/subscription');
                },
              ),
            );
          }),

          const SizedBox(height: YueSpacing.xl),

          // ── 其他 ──
              YueSectionHeader(title: '其他'),
          YueSettingsTile(
            icon: Icons.settings_outlined,
            title: '设置',
            onTap: () {
              context.push('/home/my/settings');
            },
          ),
          YueSettingsTile(
            icon: Icons.help_outline_rounded,
            title: '帮助与反馈',
            onTap: () {
              context.push('/home/my/settings/feedback');
            },
          ),
          YueSettingsTile(
            icon: Icons.info_outline_rounded,
            title: '关于月下',
            onTap: () {
              context.push('/home/my/settings/about');
            },
          ),
        ],
    );
  }

  // ── 编辑资料跳转 ──
  void _navigateToEditProfile() {
    context.push('/home/my/settings/edit-profile');
  }

  String _tierName(SubscriptionTier tier) {
    switch (tier) {
      case SubscriptionTier.free:
        return '体验版';
      case SubscriptionTier.monthly:
        return '月卡';
      case SubscriptionTier.quarterly:
        return '季卡';
    }
  }

  // ── UI 组件 ──

  Widget _upgradeCard({
    required String title,
    required String bigPrice,
    required String priceUnit,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: YueSpacing.lg),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(YueRadius.md),
        child: Container(
          padding: const EdgeInsets.all(YueSpacing.lg),
          decoration: BoxDecoration(
            color: YueColors.surface,
            borderRadius: BorderRadius.circular(YueRadius.md),
            border: Border.all(color: YueColors.divider),
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                        )),
                    const SizedBox(height: 4),
                    Text(subtitle, style: YueTypography.small),
                  ],
                ),
              ),
              RichText(
                text: TextSpan(
                  children: [
                    TextSpan(
                      text: bigPrice,
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: YueColors.accent,
                      ),
                    ),
                    TextSpan(
                      text: priceUnit,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
color: YueColors.accent.withValues(alpha: 0.7),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: YueSpacing.sm),
              const Icon(Icons.chevron_right,
                  color: YueColors.textTertiary, size: 20),
            ],
          ),
        ),
      ),
    );
  }
}
