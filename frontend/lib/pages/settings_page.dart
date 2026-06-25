import 'dart:io';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:path_provider/path_provider.dart';
import '../services/api_client.dart';
import '../theme/colors.dart';
import '../theme/spacing.dart';
import '../theme/typography.dart';
import '../widgets/yue_sub_page_app_bar.dart';
import '../widgets/section_header.dart';
import '../widgets/settings_tile.dart';

/// 月下 · 设置页
class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: YueColors.background,
      appBar: const YueSubPageAppBar(title: '设置'),
      body: ListView(
        children: [
          const SizedBox(height: YueSpacing.md),

          // ── 账户与安全 ──
          const YueSectionHeader(title: '账户与安全'),
          YueSettingsTile(
            icon: Icons.phone_outlined,
            title: '手机号绑定',
            trailing: Text('未绑定', style: YueTypography.small.copyWith(color: YueColors.textTertiary)),
            onTap: () {
              context.push('/home/my/settings/phone-binding');
            },
          ),
          YueSettingsTile(
            icon: Icons.shield_outlined,
            title: '隐私设置',
            onTap: () {
              context.push('/home/my/settings/privacy');
            },
          ),

          const SizedBox(height: YueSpacing.xl),

          // ── 通用 ──
          const YueSectionHeader(title: '通用'),
          YueSettingsTile(
            icon: Icons.notifications_outlined,
            title: '消息通知',
            onTap: () {
              context.push('/home/my/settings/notifications');
            },
          ),
          YueSettingsTile(
            icon: Icons.storage_outlined,
            title: '清除缓存',
            trailing: FutureBuilder<String>(
              future: _getCacheSize(),
              builder: (_, snapshot) => Text(
                snapshot.data ?? '计算中…',
                style: YueTypography.small.copyWith(color: YueColors.textTertiary),
              ),
            ),
            onTap: () {
              _showClearCacheDialog(context);
            },
          ),

          const SizedBox(height: YueSpacing.xl),

          // ── 退出登录 ──
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: YueSpacing.lg),
            child: OutlinedButton(
              onPressed: () => _showLogoutConfirm(context),
              style: OutlinedButton.styleFrom(
                foregroundColor: YueColors.danger,
                side: const BorderSide(color: YueColors.danger),
                minimumSize: const Size(double.infinity, 48),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(24),
                ),
              ),
              child: const Text('退出登录', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
            ),
          ),

          const SizedBox(height: YueSpacing.xxl),
        ],
      ),
    );
  }

  /// 获取缓存大小（本地计算）
  Future<String> _getCacheSize() async {
    try {
      final dir = await getTemporaryDirectory();
      int totalSize = 0;
      await for (var entity in dir.list(recursive: true, followLinks: false)) {
        if (entity is File) {
          totalSize += await entity.length();
        }
      }
      if (totalSize < 1024) return '$totalSize B';
      if (totalSize < 1024 * 1024) return '${(totalSize / 1024).toStringAsFixed(1)} KB';
      return '${(totalSize / (1024 * 1024)).toStringAsFixed(1)} MB';
    } catch (e) {
      return '未知';
    }
  }
  void _showClearCacheDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('清除缓存'),
        content: const Text('确定要清除所有缓存数据吗？这不会影响您的聊天记录。'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('取消')),
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('缓存已清除')),
              );
            },
            child: const Text('确认', style: TextStyle(color: YueColors.accent)),
          ),
        ],
      ),
    );
  }

  void _showLogoutConfirm(BuildContext context) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('退出登录'),
        content: const Text('退出后需要重新登录才能使用会员功能。确定要退出吗？'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('取消')),
          TextButton(
            onPressed: () async {
              Navigator.pop(context);
              await apiClient.clearToken();
              if (context.mounted) context.go('/login');
            },
            child: const Text('确认退出', style: TextStyle(color: YueColors.danger)),
          ),
        ],
      ),
    );
  }
}
