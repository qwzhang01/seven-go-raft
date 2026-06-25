import 'package:flutter/material.dart';
import '../services/api_client.dart';
import '../theme/colors.dart';
import '../theme/spacing.dart';
import '../theme/typography.dart';
import '../widgets/yue_card.dart';
import '../widgets/yue_primary_button.dart';
import '../widgets/yue_text_field.dart';
import '../widgets/yue_sub_page_app_bar.dart';

/// 月下 · 帮助与反馈页
class FeedbackPage extends StatefulWidget {
  const FeedbackPage({super.key});

  @override
  State<FeedbackPage> createState() => _FeedbackPageState();
}

class _FeedbackPageState extends State<FeedbackPage> {
  final _feedbackController = TextEditingController();
  final _contactController = TextEditingController();
  int _selectedCategory = 0;

  final List<String> _categories = ['功能建议', 'Bug反馈', '内容举报', '其他'];

  @override
  void dispose() {
    _feedbackController.dispose();
    _contactController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: YueColors.background,
      appBar: const YueSubPageAppBar(title: '帮助与反馈'),
      body: ListView(
        physics: const ClampingScrollPhysics(),
        padding: const EdgeInsets.all(YueSpacing.lg),
        children: [
          // ── 常见问题 ──
          Text('常见问题',
              style: YueTypography.caption.copyWith(
                color: YueColors.textSecondary,
                fontWeight: FontWeight.w600,
              )),
          const SizedBox(height: YueSpacing.sm),
          _faqCard(
            question: '如何升级会员？',
            answer: '在「我的」页面，点击升级月卡或季卡，按提示完成支付即可。',
          ),
          const SizedBox(height: YueSpacing.sm),
          _faqCard(
            question: '消息数量有限制吗？',
            answer: '体验版每日有消息上限，升级月卡或季卡后即可无限畅聊。',
          ),
          const SizedBox(height: YueSpacing.sm),
          _faqCard(
            question: '如何删除聊天记录？',
            answer: '长按聊天列表中的对话，选择「删除」即可。',
          ),

          const SizedBox(height: YueSpacing.xl),

          // ── 反馈类型 ──
          Text('反馈类型',
              style: YueTypography.caption.copyWith(
                color: YueColors.textSecondary,
                fontWeight: FontWeight.w600,
              )),
          const SizedBox(height: YueSpacing.sm),
          Wrap(
            spacing: YueSpacing.sm,
            children: List.generate(_categories.length, (index) {
              final isSelected = _selectedCategory == index;
              return ChoiceChip(
                label: Text(_categories[index]),
                selected: isSelected,
                onSelected: (_) {
                  setState(() => _selectedCategory = index);
                },
                backgroundColor: YueColors.surface,
                selectedColor: YueColors.primaryLight,
                labelStyle: TextStyle(
                  fontSize: 13,
                  color: isSelected ? Colors.white : YueColors.textPrimary,
                ),
                side: BorderSide(
                  color: isSelected ? YueColors.primary : YueColors.divider,
                ),
              );
            }),
          ),

          const SizedBox(height: YueSpacing.xl),

          // ── 反馈内容 ──
          Text('反馈内容',
              style: YueTypography.caption.copyWith(
                color: YueColors.textSecondary,
                fontWeight: FontWeight.w600,
              )),
          const SizedBox(height: YueSpacing.sm),
          YueTextField(
            controller: _feedbackController,
            maxLines: 6,
            hintText: '请详细描述您的问题或建议…',
          ),

          const SizedBox(height: YueSpacing.lg),

          // ── 联系方式 ──
          Text('联系方式（选填）',
              style: YueTypography.caption.copyWith(
                color: YueColors.textSecondary,
                fontWeight: FontWeight.w600,
              )),
          const SizedBox(height: YueSpacing.sm),
          YueTextField(
            controller: _contactController,
            hintText: '手机号或邮箱，方便我们回复您',
            prefixIcon: Icons.alternate_email,
          ),

          const SizedBox(height: YueSpacing.xl),

          // ── 提交按钮 ──
          YuePrimaryButtonSmall(
            text: '提交反馈',
            onPressed: _submitFeedback,
          ),

          const SizedBox(height: YueSpacing.xxxl),
        ],
      ),
    );
  }

  Widget _faqCard({required String question, required String answer}) {
    return ExpansionTile(
      tilePadding: const EdgeInsets.symmetric(horizontal: YueSpacing.lg),
      childrenPadding: const EdgeInsets.fromLTRB(
          YueSpacing.lg, 0, YueSpacing.lg, YueSpacing.md),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(YueRadius.md),
        side: const BorderSide(color: YueColors.divider),
      ),
      collapsedShape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(YueRadius.md),
        side: const BorderSide(color: YueColors.divider),
      ),
      title: Text(question,
          style: const TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w500,
            color: YueColors.textPrimary,
          )),
      children: [
        YueCard(
          padding: const EdgeInsets.symmetric(horizontal: YueSpacing.lg, vertical: YueSpacing.sm),
          showBorder: false,
          child: Text(answer,
              style: YueTypography.caption.copyWith(
                color: YueColors.textSecondary,
                height: 1.5,
              )),
        ),
      ],
    );
  }

  Future<void> _submitFeedback() async {
    final content = _feedbackController.text.trim();
    if (content.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('请输入反馈内容')),
      );
      return;
    }

    // 调用后端 API 提交反馈（使用全局单例，已 init 过 _baseUrl）
    final category = _categories[_selectedCategory];
    final contact = _contactController.text.trim();
    try {
      await apiClient.submitFeedback(
        category: category,
        content: content,
        contact: contact.isNotEmpty ? contact : null,
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('感谢您的反馈，我们会尽快处理！'),
            backgroundColor: YueColors.accent,
          ),
        );
        _feedbackController.clear();
        _contactController.clear();
        setState(() => _selectedCategory = 0);
      }
    } catch (e, stack) {
      debugPrint('提交反馈异常: $e\n$stack');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('提交失败: $e'),
            backgroundColor: YueColors.danger,
          ),
        );
      }
    }
  }
}
