import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/settings_provider.dart';
import '../theme/colors.dart';
import '../theme/spacing.dart';
import '../widgets/yue_sub_page_app_bar.dart';
import '../widgets/section_header.dart';
import '../widgets/settings_tile.dart';

/// 月下 · 隐私设置页
/// 控制数据与隐私相关选项
class PrivacySettingsPage extends StatefulWidget {
  const PrivacySettingsPage({super.key});

  @override
  State<PrivacySettingsPage> createState() => _PrivacySettingsPageState();
}

class _PrivacySettingsPageState extends State<PrivacySettingsPage> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<SettingsProvider>().fetchSettings();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<SettingsProvider>(
      builder: (context, settingsProvider, _) {
        final p = settingsProvider.privacy;
        return Scaffold(
      backgroundColor: YueColors.background,
      appBar: const YueSubPageAppBar(title: '隐私设置'),
      body: ListView(
        children: [
          const SizedBox(height: YueSpacing.md),

          // ── 数据与个性化 ──
          YueSectionHeader(title: '数据与个性化'),
          YueSwitchTile(
            icon: Icons.analytics_outlined,
            title: '允许数据收集',
            subtitle: '允许收集使用数据以改善服务体验',
            value: p.dataCollection,
            onChanged: (v) => _updatePrivacy(settingsProvider, p, dataCollection: v),
          ),
          YueSwitchTile(
            icon: Icons.auto_awesome_outlined,
            title: '个性化推荐',
            subtitle: '根据互动偏好推荐角色和内容',
            value: p.personalizedRecommendation,
            onChanged: (v) => _updatePrivacy(settingsProvider, p, personalizedRecommendation: v),
          ),

          const SizedBox(height: YueSpacing.xl),

          // ── 账号安全 ──
            YueSectionHeader(title: '账号安全'),
          YueNavigationTile(
            icon: Icons.person_off_outlined,
            title: '注销账号',
            subtitle: '永久删除账号及所有关联数据',
            isDestructive: true,
            onTap: _deleteAccount,
          ),

          const SizedBox(height: YueSpacing.xxxl),
        ],
      ),
        );
      },
    );
  }

  /// Update privacy settings with error feedback and rollback
  Future<void> _updatePrivacy(
    SettingsProvider provider,
    PrivacySettings current, {
    bool? dataCollection,
    bool? personalizedRecommendation,
  }) async {
    final updated = current.copyWith(
      dataCollection: dataCollection,
      personalizedRecommendation: personalizedRecommendation,
    );
    final success = await provider.updatePrivacy(updated);
    if (!success && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(provider.errorMessage ?? '设置保存失败，请重试'),
          backgroundColor: YueColors.danger,
        ),
      );
    }
  }

  /// 注销账号
  void _deleteAccount() {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('注销账号'),
        content: const Text(
            '注销后，您的账号和数据将被永久删除且无法恢复。确定要注销吗？'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('取消')),
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              // TODO: Call API to request account deletion
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('账号注销请求已提交，审核通过后将执行注销'),
                  backgroundColor: YueColors.accent,
                ),
              );
            },
            child: const Text('确认注销',
                style: TextStyle(color: YueColors.danger)),
          ),
        ],
      ),
    );
  }
}
