/// 月下 · 统一角色头像组件
///
/// 提取自多个页面的重复 CircleAvatar + LinearGradient 模式：
/// - chat_page AppBar: 32x32 角色头像（渐变 + 居中图标）
/// - chat_list: 48x48 聊天列表头像（渐变 + 居中图标 + 未读角标）
/// - plaza_page: 44x44 迷你头像（渐变 + 居中图标 + 选中边框）
/// - character_profile_page: 80x80 大号头像
///
/// 使用方式：
/// ```dart
/// CharacterAvatar(
///   icon: Icons.coffee_outlined,
///   avatarColor: Color(0xFF6B4E3D),
///   size: CharacterAvatarSize.md,
/// )
/// ```
library;

import 'package:flutter/material.dart';
import '../theme/colors.dart';

/// 角色头像尺寸枚举
enum CharacterAvatarSize {
  /// 小号 32px（AppBar 头像）
  sm(32, 16),
  /// 中号 48px（聊天列表头像）
  md(48, 24),
  /// 大号 80px（角色档案头像）
  lg(80, 40);

  final double size;
  final double iconSize;

  const CharacterAvatarSize(this.size, this.iconSize);
}

/// 统一角色头像组件
///
/// 优先使用角色图片（assets/images/role/{id}.png），
/// 无图片时降级为渐变背景 + 居中图标。
/// 可选未读角标、选中边框。
class CharacterAvatar extends StatelessWidget {
  final IconData icon;
  final Color avatarColor;
  final CharacterAvatarSize size;
  final int? badgeCount;
  final bool isSelected;
  final VoidCallback? onTap;
  final String? imagePath;

  const CharacterAvatar({
    super.key,
    required this.icon,
    required this.avatarColor,
    this.size = CharacterAvatarSize.md,
    this.badgeCount,
    this.isSelected = false,
    this.onTap,
    this.imagePath,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          // 主圆形头像
          AnimatedContainer(
            duration: const Duration(milliseconds: 300),
            width: size.size,
            height: size.size,
            decoration: BoxDecoration(
              gradient: imagePath == null
                  ? LinearGradient(
                      colors: [
                        avatarColor,
                        avatarColor.withValues(alpha: 0.8),
                      ],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    )
                  : null,
              color: imagePath != null ? Colors.transparent : null,
              borderRadius: BorderRadius.circular(size.size / 2),
              border: isSelected
                  ? Border.all(color: YueColors.accent, width: 2)
                  : null,
              image: imagePath != null
                  ? DecorationImage(
                      image: AssetImage(imagePath!),
                      fit: BoxFit.cover,
                    )
                  : null,
            ),
            child: Center(
              child: imagePath != null
                  ? null  // 有图片时不再叠加图标
                  : Icon(icon, size: size.iconSize, color: Colors.white),
            ),
          ),
          // 未读角标
          if (badgeCount != null && badgeCount! > 0)
            Positioned(
              right: 0,
              top: 0,
              child: Container(
                width: 14,
                height: 14,
                decoration: BoxDecoration(
                  color: YueColors.accent,
                  shape: BoxShape.circle,
                  border: Border.all(color: YueColors.background, width: 2),
                ),
                child: Center(
                  child: Text(
                    '${badgeCount! > 99 ? '99+' : badgeCount}',
                    style: const TextStyle(
                      fontSize: 8,
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
