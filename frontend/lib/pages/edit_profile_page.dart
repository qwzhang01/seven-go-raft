import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/user_provider.dart';
import '../theme/colors.dart';
import '../theme/spacing.dart';
import '../theme/typography.dart';
import '../widgets/yue_card.dart';
import '../widgets/yue_text_field.dart';
import '../widgets/yue_bottom_sheet.dart';
import '../widgets/character_avatar.dart';
import '../widgets/section_header.dart';
import '../widgets/yue_sub_page_app_bar.dart';

/// 月下 · 编辑用户资料页
class EditProfilePage extends StatefulWidget {
  const EditProfilePage({super.key});

  @override
  State<EditProfilePage> createState() => _EditProfilePageState();
}

class _EditProfilePageState extends State<EditProfilePage> {
  late final TextEditingController _nicknameController;
  late final TextEditingController _bioController;
  String _selectedGender = '未设置';
  String _selectedBirthday = '未设置';

  final List<String> _genderOptions = ['未设置', '男', '女', '其他'];

  @override
  void initState() {
    super.initState();
    final profile = context.read<UserProvider>().profile;
    _nicknameController = TextEditingController(text: profile?.nickname ?? '');
    _bioController = TextEditingController(text: profile?.bio ?? '');
    _selectedGender = profile?.gender ?? '未设置';
    _selectedBirthday = profile?.birthday ?? '未设置';
  }

  @override
  void dispose() {
    _nicknameController.dispose();
    _bioController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: YueColors.background,
      appBar: YueSubPageAppBar(
        title: '编辑资料',
        actions: [
          TextButton(
            onPressed: _saveProfile,
            child: Text('保存',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: YueColors.accent,
                )),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.symmetric(horizontal: YueSpacing.lg),
        children: [
          // ── 头像 ──
          Center(
            child: GestureDetector(
              onTap: () {
                // TODO: Pick and upload avatar image
              },
              child: Stack(
                children: [
                  const CharacterAvatar(
                    icon: Icons.person,
                    avatarColor: YueColors.surfaceWarm,
                    size: CharacterAvatarSize.lg,
                  ),
                  Positioned(
                    right: 0,
                    bottom: 0,
                    child: Container(
                      width: 32,
                      height: 32,
                      decoration: BoxDecoration(
                        color: YueColors.primary,
                        shape: BoxShape.circle,
                        border: Border.all(color: YueColors.background, width: 2),
                      ),
                      child: const Icon(Icons.camera_alt,
                          color: Colors.white, size: 16),
                    ),
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: YueSpacing.lg),

          // ── 昵称（主流APP风格：大号独立输入框，类似微信/抖音） ──
          YueTextField(
            controller: _nicknameController,
            hintText: '设置昵称',
            textAlign: TextAlign.center,
            borderRadius: 0,
          ),

          const SizedBox(height: YueSpacing.xl),

          // ── 个人信息 ──
              YueSectionHeader(title: '个人信息'),
          const SizedBox(height: YueSpacing.sm),

          // 性别
          _editField(
            label: '性别',
            child: GestureDetector(
              onTap: () => _showGenderPicker(),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(_selectedGender,
                      style: TextStyle(
                        fontSize: 15,
                        color: _selectedGender == '未设置'
                            ? YueColors.textTertiary
                            : YueColors.textPrimary,
                      )),
                  const SizedBox(width: YueSpacing.xs),
                  const Icon(Icons.chevron_right,
                      color: YueColors.textTertiary, size: 18),
                ],
              ),
            ),
          ),

          const SizedBox(height: YueSpacing.sm),

          // 生日
          _editField(
            label: '生日',
            child: GestureDetector(
              onTap: () => _showBirthdayPicker(),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(_selectedBirthday,
                      style: TextStyle(
                        fontSize: 15,
                        color: _selectedBirthday == '未设置'
                            ? YueColors.textTertiary
                            : YueColors.textPrimary,
                      )),
                  const SizedBox(width: YueSpacing.xs),
                  const Icon(Icons.chevron_right,
                      color: YueColors.textTertiary, size: 18),
                ],
              ),
            ),
          ),

          const SizedBox(height: YueSpacing.xl),

          // ── 个人简介 ──
              YueSectionHeader(title: '个人简介'),
          const SizedBox(height: YueSpacing.sm),
          YueTextField(
            controller: _bioController,
            maxLines: 4,
            maxLength: 120,
            hintText: '写点什么介绍自己吧…',
          ),

          const SizedBox(height: YueSpacing.xxxl),
        ],
      ),
    );
  }

  Widget _editField({required String label, required Widget child}) {
    return YueCard(
      child: Row(
        children: [
          Text(label,
              style: const TextStyle(
                fontSize: 15,
                color: YueColors.textPrimary,
                fontWeight: FontWeight.w500,
              )),
          const Spacer(),
          Flexible(child: child),
        ],
      ),
    );
  }

  void _showGenderPicker() {
    showYueBottomSheet(
      context: context,
      builder: (_) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: YueSpacing.md),
            Text('选择性别', style: YueTypography.h2),
            const SizedBox(height: YueSpacing.lg),
            ..._genderOptions.map((option) => ListTile(
                  title: Text(option, textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 16,
                        color: option == _selectedGender
                            ? YueColors.accent
                            : YueColors.textPrimary,
                        fontWeight: option == _selectedGender
                            ? FontWeight.w600
                            : FontWeight.normal,
                      )),
                  onTap: () {
                    setState(() => _selectedGender = option);
                    Navigator.pop(context);
                  },
                )),
            const SizedBox(height: YueSpacing.xl),
          ],
        ),
      ),
    );
  }

  void _showBirthdayPicker() {
    showDatePicker(
      context: context,
      initialDate: DateTime(2000, 1, 1),
      firstDate: DateTime(1950, 1, 1),
      lastDate: DateTime.now(),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: Theme.of(context).colorScheme.copyWith(
              primary: YueColors.primary,
            ),
          ),
          child: child!,
        );
      },
    ).then((date) {
      if (date != null) {
        setState(() {
          _selectedBirthday = '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
        });
      }
    });
  }

  void _saveProfile() {
    final nickname = _nicknameController.text.trim();
    if (nickname.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('昵称不能为空')),
      );
      return;
    }

    context.read<UserProvider>().updateProfile(
      nickname: nickname,
      bio: _bioController.text.trim(),
      gender: _selectedGender == '未设置' ? null : _selectedGender,
      birthday: _selectedBirthday == '未设置' ? null : _selectedBirthday,
    ).then((success) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(success ? '资料已保存' : '保存失败，请重试'),
          backgroundColor: success ? YueColors.accent : YueColors.danger,
        ),
      );
      if (success) Navigator.pop(context);
    });
  }
}
