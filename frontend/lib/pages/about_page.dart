import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../theme/colors.dart';
import '../theme/spacing.dart';
import '../theme/typography.dart';
import '../widgets/yue_card.dart';
import '../widgets/yue_sub_page_app_bar.dart';

/// 月下 · 关于页
class AboutPage extends StatelessWidget {
  const AboutPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: YueColors.background,
      appBar: const YueSubPageAppBar(title: '关于月下'),
      body: ListView(
        children: [
          const SizedBox(height: YueSpacing.xxl),

          // ── Logo & 品牌信息 ──
          Center(
            child: Column(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(20),
                  child: Image.asset(
                    'assets/images/logo.png',
                    width: 80,
                    height: 80,
                    fit: BoxFit.cover,
                  ),
                ),
                const SizedBox(height: YueSpacing.lg),
                Text('月下',
                    style: YueTypography.h1.copyWith(
                      fontWeight: FontWeight.bold,
                      color: YueColors.textPrimary,
                    )),
                const SizedBox(height: YueSpacing.xs),
                Text('月下有酒，陪你天涯一味',
                    style: YueTypography.caption.copyWith(
                      color: YueColors.textSecondary,
                    )),
                const SizedBox(height: YueSpacing.md),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                  decoration: BoxDecoration(
                    color: YueColors.surfaceWarm,
                    borderRadius: BorderRadius.circular(YueRadius.full),
                  ),
                  child: Text('v1.0.0',
                      style: YueTypography.small.copyWith(
                        color: YueColors.textSecondary,
                        fontWeight: FontWeight.w600,
                      )),
                ),
              ],
            ),
          ),

          const SizedBox(height: YueSpacing.xxl),

          // ── 功能介绍 ──
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: YueSpacing.lg),
            child: YueCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('产品介绍',
                      style: YueTypography.caption.copyWith(
                        color: YueColors.textSecondary,
                        fontWeight: FontWeight.w600,
                      )),
                  const SizedBox(height: YueSpacing.sm),
                  Text(
'月下是一款赛博闺蜜/赛博对象互动应用，在这里你可以遇见不同的角色，与他们展开独特的赛博关系旅程——一起勇闯天涯。每一个角色都有自己的性格、故事和与你相处的方式。',
                    style: YueTypography.body.copyWith(
                      color: YueColors.textPrimary,
                      height: 1.6,
                    ),
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: YueSpacing.lg),

          // ── 信息列表 ──
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: YueSpacing.lg),
            child: YueCard(
              child: Column(
                children: [
                  _infoRow('版本号', '1.0.0'),
                  const Divider(height: 0, indent: YueSpacing.lg, endIndent: YueSpacing.lg),
                  _infoRow('构建号', '2026.06.19'),
                  const Divider(height: 0, indent: YueSpacing.lg, endIndent: YueSpacing.lg),
                  _infoRow('技术支持', 'Seven'),
                ],
              ),
            ),
          ),

          const SizedBox(height: YueSpacing.lg),

          // ── 法律链接 ──
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: YueSpacing.lg),
            child: YueCard(
              child: Column(
                children: [
                  ListTile(
                    title: Text('用户协议', style: TextStyle(fontSize: 16, color: YueColors.textPrimary)),
                    trailing: Icon(Icons.chevron_right, color: YueColors.textTertiary, size: 20),
                    onTap: () {
                      context.push('/home/my/settings/user-agreement');
                    },
                  ),
                  const Divider(height: 0, indent: YueSpacing.lg, endIndent: YueSpacing.lg),
                  ListTile(
                    title: Text('隐私政策', style: TextStyle(fontSize: 16, color: YueColors.textPrimary)),
                    trailing: Icon(Icons.chevron_right, color: YueColors.textTertiary, size: 20),
                    onTap: () {
                      context.push('/home/my/settings/privacy-policy');
                    },
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: YueSpacing.xxxl),

          // ── 底部版权 ──
          Center(
            child: Text(
              '© 2026 月下 · All Rights Reserved',
              style: YueTypography.small.copyWith(color: YueColors.textTertiary),
            ),
          ),

          const SizedBox(height: YueSpacing.xxxl),
        ],
      ),
    );
  }

  Widget _infoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: YueSpacing.lg,
        vertical: YueSpacing.md,
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: YueTypography.caption.copyWith(color: YueColors.textSecondary)),
          Text(value, style: YueTypography.caption.copyWith(color: YueColors.textPrimary)),
        ],
      ),
    );
  }
}
