import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/settings_provider.dart';
import '../theme/colors.dart';
import '../theme/spacing.dart';
import '../theme/typography.dart';
import '../widgets/yue_sub_page_app_bar.dart';
import '../widgets/section_header.dart';
import '../widgets/settings_tile.dart';
import '../widgets/yue_bottom_sheet.dart';
import '../widgets/yue_primary_button.dart';

/// 月下 · 消息通知设置页
/// 控制推送通知、消息提醒等
class NotificationSettingsPage extends StatefulWidget {
  const NotificationSettingsPage({super.key});

  @override
  State<NotificationSettingsPage> createState() =>
      _NotificationSettingsPageState();
}

class _NotificationSettingsPageState extends State<NotificationSettingsPage> {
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
        final n = settingsProvider.notifications;
        final enabled = n.pushEnabled;
        return Scaffold(
      backgroundColor: YueColors.background,
      appBar: const YueSubPageAppBar(title: '消息通知'),
      body: ListView(
        children: [
          const SizedBox(height: YueSpacing.md),

          // ── 总开关 ──
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: YueSpacing.lg),
            child: Container(
              padding: const EdgeInsets.all(YueSpacing.lg),
              decoration: BoxDecoration(
                color: YueColors.surface,
                borderRadius: BorderRadius.circular(YueRadius.md),
                border: Border.all(color: YueColors.divider),
              ),
              child: Row(
                children: [
                  const Icon(Icons.notifications_active,
                      color: YueColors.accent, size: 24),
                  const SizedBox(width: YueSpacing.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('允许通知',
                            style: TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.w600,
                              color: YueColors.textPrimary,
                            )),
                        const SizedBox(height: 4),
                        Text('关闭后您将不会收到任何推送通知',
                            style: YueTypography.small.copyWith(
                              color: YueColors.textTertiary,
                            )),
                      ],
                    ),
                  ),
                  Switch(
                    value: enabled,
                    onChanged: (v) {
                      _updateNotifications(settingsProvider, n, pushEnabled: v);
                    },
                    activeThumbColor: YueColors.accent,
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: YueSpacing.xl),

          // ── 通知类型 ──
          YueSectionHeader(
            title: '通知类型',
            color: enabled ? null : YueColors.textTertiary,
          ),
          YueSwitchTile(
            icon: Icons.chat_bubble_outline,
            title: '新消息提醒',
            subtitle: '收到新聊天消息时通知',
            value: n.chatMessages,
            enabled: enabled,
            onChanged: (v) => _updateNotifications(settingsProvider, n, chatMessages: v),
          ),
          YueSwitchTile(
            icon: Icons.diamond_outlined,
            title: '订阅相关提醒',
            subtitle: '会员即将到期、续费成功等通知',
            value: n.subscriptionAlerts,
            enabled: enabled,
            onChanged: (v) => _updateNotifications(settingsProvider, n, subscriptionAlerts: v),
          ),
          YueSwitchTile(
            icon: Icons.smart_toy_outlined,
            title: '角色主动联系',
            subtitle: '角色主动联系您时通知',
            value: n.characterProactive,
            enabled: enabled,
            onChanged: (v) => _updateNotifications(settingsProvider, n, characterProactive: v),
          ),
          YueSwitchTile(
            icon: Icons.favorite_outline,
            title: '关系变动提醒',
            subtitle: '角色与您建立关系时通知',
            value: n.relationUpdates,
            enabled: enabled,
            onChanged: (v) => _updateNotifications(settingsProvider, n, relationUpdates: v),
          ),
          YueSwitchTile(
            icon: Icons.campaign_outlined,
            title: '活动与推广',
            subtitle: '限时优惠、新角色上线等运营消息',
            value: n.marketing,
            enabled: enabled,
            onChanged: (v) => _updateNotifications(settingsProvider, n, marketing: v),
          ),

          const SizedBox(height: YueSpacing.xl),

          // ── 提醒方式 ──
          YueSectionHeader(
            title: '提醒方式',
            color: enabled ? null : YueColors.textTertiary,
          ),
          YueSwitchTile(
            icon: Icons.volume_up_outlined,
            title: '声音',
            subtitle: '收到通知时播放提示音',
            value: n.soundEnabled,
            enabled: enabled,
            onChanged: (v) => _updateNotifications(settingsProvider, n, soundEnabled: v),
          ),
          YueSwitchTile(
            icon: Icons.vibration_outlined,
            title: '震动',
            subtitle: '收到通知时震动提醒',
            value: n.vibrationEnabled,
            enabled: enabled,
            onChanged: (v) => _updateNotifications(settingsProvider, n, vibrationEnabled: v),
          ),

          const SizedBox(height: YueSpacing.xl),

          // ── 免打扰 ──
          YueSectionHeader(title: '免打扰'),
          YueSwitchTile(
            icon: Icons.do_not_disturb_on_outlined,
            title: '免打扰时段',
            subtitle: '设置期间不推送通知',
            value: n.quietHoursEnabled,
            enabled: enabled,
            onChanged: (v) => _updateNotifications(settingsProvider, n, quietHoursEnabled: v),
          ),
          YueNavigationTile(
            icon: Icons.schedule_outlined,
            title: '设置时段',
            subtitle: n.quietHoursStart != null
                ? '${n.quietHoursStart} - ${n.quietHoursEnd}'
                : '未设置',
            enabled: enabled && n.quietHoursEnabled,
            onTap: _setQuietHours,
          ),

          const SizedBox(height: YueSpacing.xxxl),
        ],
      ),
        );
      },
    );
  }

  /// Update notification settings with error feedback and rollback
  Future<void> _updateNotifications(
    SettingsProvider provider,
    NotificationSettings current, {
    bool? pushEnabled,
    bool? chatMessages,
    bool? subscriptionAlerts,
    bool? characterProactive,
    bool? relationUpdates,
    bool? marketing,
    bool? soundEnabled,
    bool? vibrationEnabled,
    bool? quietHoursEnabled,
    String? quietHoursStart,
    String? quietHoursEnd,
  }) async {
    final updated = current.copyWith(
      pushEnabled: pushEnabled,
      chatMessages: chatMessages,
      subscriptionAlerts: subscriptionAlerts,
      characterProactive: characterProactive,
      relationUpdates: relationUpdates,
      marketing: marketing,
      soundEnabled: soundEnabled,
      vibrationEnabled: vibrationEnabled,
      quietHoursEnabled: quietHoursEnabled,
      quietHoursStart: quietHoursStart,
      quietHoursEnd: quietHoursEnd,
    );
    final success = await provider.updateNotifications(updated);
    if (!success && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(provider.errorMessage ?? '设置保存失败，请重试'),
          backgroundColor: YueColors.danger,
        ),
      );
    }
  }


  /// 设置免打扰时段
  void _setQuietHours() {
    final settingsProvider = context.read<SettingsProvider>();
    showYueBottomSheet(
      context: context,
      builder: (_) => _QuietHoursSheet(
        onConfirm: (start, end) async {
          await _updateNotifications(
            settingsProvider,
            settingsProvider.notifications,
            quietHoursEnabled: true,
            quietHoursStart: start,
            quietHoursEnd: end,
          );
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text('免打扰时段已设置为 $start - $end'),
                backgroundColor: YueColors.accent,
              ),
            );
          }
        },
      ),
    );
  }
}

/// 免打扰时段选择器
class _QuietHoursSheet extends StatefulWidget {
  final void Function(String start, String end) onConfirm;

  const _QuietHoursSheet({required this.onConfirm});

  @override
  State<_QuietHoursSheet> createState() => _QuietHoursSheetState();
}

class _QuietHoursSheetState extends State<_QuietHoursSheet> {
  TimeOfDay _startTime = const TimeOfDay(hour: 22, minute: 0);
  TimeOfDay _endTime = const TimeOfDay(hour: 8, minute: 0);

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(YueSpacing.xl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 32,
              height: 4,
              decoration: BoxDecoration(
                color: YueColors.divider,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(height: YueSpacing.lg),
            Text('免打扰时段', style: YueTypography.h2),
            const SizedBox(height: YueSpacing.md),
            Text('设置期间不会收到推送通知',
                style: YueTypography.small.copyWith(
                  color: YueColors.textSecondary,
                )),
            const SizedBox(height: YueSpacing.xl),

            // 开始时间
            Row(
              children: [
                Text('开始时间',
                    style: YueTypography.caption.copyWith(
                      color: YueColors.textSecondary,
                      fontWeight: FontWeight.w600,
                    )),
                const Spacer(),
                GestureDetector(
                  onTap: () => _pickTime(true),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: YueSpacing.md, vertical: YueSpacing.sm),
                    decoration: BoxDecoration(
                      color: YueColors.background,
                      borderRadius: BorderRadius.circular(YueRadius.md),
                      border: Border.all(color: YueColors.divider),
                    ),
                    child: Text(_formatTime(_startTime),
                        style: const TextStyle(
                          fontSize: 16,
                          color: YueColors.textPrimary,
                          fontWeight: FontWeight.w600,
                        )),
                  ),
                ),
              ],
            ),
            const SizedBox(height: YueSpacing.md),

            // 结束时间
            Row(
              children: [
                Text('结束时间',
                    style: YueTypography.caption.copyWith(
                      color: YueColors.textSecondary,
                      fontWeight: FontWeight.w600,
                    )),
                const Spacer(),
                GestureDetector(
                  onTap: () => _pickTime(false),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: YueSpacing.md, vertical: YueSpacing.sm),
                    decoration: BoxDecoration(
                      color: YueColors.background,
                      borderRadius: BorderRadius.circular(YueRadius.md),
                      border: Border.all(color: YueColors.divider),
                    ),
                    child: Text(_formatTime(_endTime),
                        style: const TextStyle(
                          fontSize: 16,
                          color: YueColors.textPrimary,
                          fontWeight: FontWeight.w600,
                        )),
                  ),
                ),
              ],
            ),
            const SizedBox(height: YueSpacing.xl),

            // 确认按钮
            YuePrimaryButton(
              text: '确认',
              onPressed: () {
                final start = _formatTime(_startTime);
                final end = _formatTime(_endTime);
                widget.onConfirm(start, end);
                Navigator.pop(context);
              },
              height: 48,
              borderRadius: 24,
              backgroundColor: YueColors.primary,
            ),
            const SizedBox(height: YueSpacing.xxxl),
          ],
        ),
      ),
    );
  }

  Future<void> _pickTime(bool isStart) async {
    final time = await showTimePicker(
      context: context,
      initialTime: isStart ? _startTime : _endTime,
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
    );
    if (time != null) {
      setState(() {
        if (isStart) {
          _startTime = time;
        } else {
          _endTime = time;
        }
      });
    }
  }

  String _formatTime(TimeOfDay time) {
    return '${time.hour.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')}';
  }
}
