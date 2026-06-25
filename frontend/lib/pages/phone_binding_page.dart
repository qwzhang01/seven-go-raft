import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/user_provider.dart';
import '../theme/colors.dart';
import '../theme/spacing.dart';
import '../theme/typography.dart';
import '../widgets/yue_card.dart';
import '../widgets/yue_primary_button.dart';
import '../widgets/yue_text_field.dart';
import '../widgets/yue_sub_page_app_bar.dart';

/// 月下 · 手机号绑定页
/// 支持首次绑定和换绑手机号
class PhoneBindingPage extends StatefulWidget {
  /// 是否为换绑模式（已有手机号时更换）
  final bool isChangeMode;

  const PhoneBindingPage({super.key, this.isChangeMode = false});

  @override
  State<PhoneBindingPage> createState() => _PhoneBindingPageState();
}

class _PhoneBindingPageState extends State<PhoneBindingPage> {
  final _phoneController = TextEditingController();
  final _codeController = TextEditingController();
  int _countdown = 0;
  bool _isLoading = false;
  Timer? _countdownTimer;

  @override
  void dispose() {
    _phoneController.dispose();
    _codeController.dispose();
    _countdownTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final title = widget.isChangeMode ? '换绑手机号' : '绑定手机号';
    return Scaffold(
      backgroundColor: YueColors.background,
      appBar: YueSubPageAppBar(title: title),
      body: ListView(
        padding: const EdgeInsets.all(YueSpacing.lg),
        children: [
          const SizedBox(height: YueSpacing.xl),

          // ── 说明文字 ──
          Text(
            widget.isChangeMode
                ? '更换绑定手机号后，下次可使用新手机号登录。'
                : '绑定手机号可用于登录和找回密码，同时保障账号安全。',
            style: YueTypography.caption.copyWith(
              color: YueColors.textSecondary,
              height: 1.6,
            ),
          ),

          const SizedBox(height: YueSpacing.xxl),

          // ── 当前绑定手机号（换绑模式显示） ──
          if (widget.isChangeMode) ...[            Consumer<UserProvider>(
              builder: (context, userProvider, _) {
                final phone = userProvider.profile?.phone;
                return YueCard(
                  child: Row(
                    children: [
                      Icon(Icons.phone_android,
                          color: YueColors.textSecondary, size: 20),
                      const SizedBox(width: YueSpacing.md),
                      Text(
                        phone != null
                            ? '当前手机号：${_maskPhone(phone)}'
                            : '当前手机号：未绑定',
                        style: YueTypography.caption.copyWith(
                          color: YueColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
            const SizedBox(height: YueSpacing.xl),
          ],
          // ── 手机号输入 ──
          Text('手机号',
              style: YueTypography.caption.copyWith(
                color: YueColors.textSecondary,
                fontWeight: FontWeight.w600,
              )),
          const SizedBox(height: YueSpacing.sm),
          YueTextField(
            hintText: '请输入手机号',
            prefixIcon: Icons.phone_outlined,
            keyboardType: TextInputType.phone,
          ),

          const SizedBox(height: YueSpacing.xl),

          // ── 验证码输入 ──
          Text('验证码',
              style: YueTypography.caption.copyWith(
                color: YueColors.textSecondary,
                fontWeight: FontWeight.w600,
              )),
          const SizedBox(height: YueSpacing.sm),
          Row(
            children: [
              Expanded(
                child: YueTextField(
                  hintText: '请输入验证码',
                  keyboardType: TextInputType.number,
                ),
              ),
              const SizedBox(width: YueSpacing.sm),
              SizedBox(
                width: 110,
                height: 48,
                child: OutlinedButton(
                  onPressed: _countdown > 0 ? null : _sendCode,
                  style: OutlinedButton.styleFrom(
                    foregroundColor:
                        _countdown > 0 ? YueColors.textTertiary : YueColors.accent,
                    side: BorderSide(
                      color:
                          _countdown > 0 ? YueColors.divider : YueColors.accent,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(YueRadius.md),
                    ),
                  ),
                  child: Text(
                    _countdown > 0 ? '${_countdown}s' : '获取验证码',
                    style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500),
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: YueSpacing.xxl),

          // ── 绑定/换绑按钮 ──
          YuePrimaryButton(
            text: widget.isChangeMode ? '确认换绑' : '确认绑定',
            onPressed: _isLoading ? null : _submit,
            isLoading: _isLoading,
          ),

          const SizedBox(height: YueSpacing.lg),

          // ── 底部提示 ──
          Center(
            child: Text(
              '验证码将发送至您的手机，请注意查收',
              style: YueTypography.small.copyWith(
                color: YueColors.textTertiary,
              ),
            ),
          ),

          const SizedBox(height: YueSpacing.xxxl),
        ],
      ),
    );
  }

  /// 手机号脚码脱敏
  String _maskPhone(String phone) {
    if (phone.length < 7) return phone;
    return '${phone.substring(0, 3)}****${phone.substring(phone.length - 4)}';
  }

  /// 发送验证码
  Future<void> _sendCode() async {
    final phone = _phoneController.text.trim();
    if (phone.length != 11) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('请输入正确的11位手机号')),
      );
      return;
    }

    setState(() => _isLoading = true);
    try {
      // TODO: Call API to send verification code
      // await apiClient.post('/user/send-sms', body: {'phone': phone});

      setState(() {
        _countdown = 60;
      });

      // 倒计时
      _startCountdown();

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('验证码已发送'),
            backgroundColor: YueColors.accent,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('发送失败：$e')),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  /// 倒计时（修复内存泄漏：Future.doWhile → Timer.periodic）
  void _startCountdown() {
    _countdownTimer?.cancel();
    _countdownTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      setState(() => _countdown--);
      if (_countdown <= 0) timer.cancel();
    });
  }

  /// 提交绑定
  Future<void> _submit() async {
    final phone = _phoneController.text.trim();
    final code = _codeController.text.trim();

    if (phone.length != 11) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('请输入正确的11位手机号')),
      );
      return;
    }
    if (code.length < 4) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('请输入验证码')),
      );
      return;
    }

    setState(() => _isLoading = true);
    try {
      // TODO: Call API to verify and bind phone
      // await apiClient.post('/user/bind-phone', body: {
      //   'phone': phone,
      //   'code': code,
      // });

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(widget.isChangeMode ? '手机号换绑成功' : '手机号绑定成功'),
          backgroundColor: YueColors.accent,
        ),
      );
      Navigator.pop(context, true); // 返回 true 表示绑定成功
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('操作失败：$e')),
      );
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }
}
