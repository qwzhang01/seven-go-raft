/// 月下 · 法律文档页面模板
///
/// 提取自 privacy_policy_page 和 user_agreement_page 的共享模式：
/// - 相同的页面结构（标题 + 更新日期 + 多个章节）
///
/// 使用方式：
/// ```dart
/// YueLegalPage(
///   title: '隐私政策',
///   updateDate: '2026年6月19日',
///   sections: [
///     LegalSection(title: '一、我们收集的个人信息', contents: [...]),
///   ],
/// )
/// ```
library;

import 'package:flutter/material.dart';
import '../theme/colors.dart';
import '../theme/spacing.dart';
import '../theme/typography.dart';
import '../widgets/yue_sub_page_app_bar.dart';

/// 法律文档段落内容
///
/// 可以是普通段落文字或子标题+条目列表
class LegalContent {
  final String? _paragraph;
  final LegalSubSection? _subSection;

  LegalContent.paragraph(String text) : _paragraph = text, _subSection = null;
  LegalContent.subSection(LegalSubSection sub) : _paragraph = null, _subSection = sub;

  T when<T>({
    required T Function(String text) paragraph,
    required T Function(LegalSubSection sub) subSection,
  }) {
    if (_paragraph != null) return paragraph(_paragraph);
    if (_subSection != null) return subSection(_subSection);
    throw StateError('LegalContent has neither paragraph nor subSection');
  }
}

/// 法律文档章节
class LegalSection {
  final String title;
  final List<LegalContent> contents;

  const LegalSection({
    required this.title,
    required this.contents,
  });
}

/// 法律文档子章节
class LegalSubSection {
  final String title;
  final List<String> bullets;

  const LegalSubSection({
    required this.title,
    required this.bullets,
  });
}

/// 月下法律文档页面模板
///
/// 统一了 privacy_policy_page 和 user_agreement_page 的结构和方法。
class YueLegalPage extends StatelessWidget {
  final String title;
  final String? updateDate;
  final String? effectiveDate;
  final List<LegalSection> sections;

  const YueLegalPage({
    super.key,
    required this.title,
    this.updateDate,
    this.effectiveDate,
    required this.sections,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: YueColors.background,
      appBar: YueSubPageAppBar(title: title),
      body: ListView(
        padding: const EdgeInsets.all(YueSpacing.lg),
        children: [
          // 标题
          Text(title,
              style: YueTypography.h2.copyWith(
                fontWeight: FontWeight.bold,
                color: YueColors.textPrimary,
              )),
          const SizedBox(height: YueSpacing.sm),
          // 更新/生效日期
          if (updateDate != null || effectiveDate != null)
            Text(
              [
                if (updateDate != null) '更新日期：$updateDate',
                if (effectiveDate != null) '生效日期：$effectiveDate',
              ].join('\n'),
              style: YueTypography.small.copyWith(
                color: YueColors.textSecondary,
              ),
            ),
          const SizedBox(height: YueSpacing.xl),
          // 各章节内容
          for (final section in sections) ...[
            ..._buildSection(section),
          ],
          const SizedBox(height: YueSpacing.xxxl),
        ],
      ),
    );
  }

  List<Widget> _buildSection(LegalSection section) {
    return [
      Padding(
        padding: const EdgeInsets.only(top: YueSpacing.lg, bottom: YueSpacing.sm),
        child: Text(section.title,
            style: YueTypography.body.copyWith(
              fontWeight: FontWeight.w600,
              color: YueColors.textPrimary,
            )),
      ),
      for (final content in section.contents) _buildContent(content),
    ];
  }

  Widget _buildContent(LegalContent content) {
    return content.when(
      paragraph: (text) => Padding(
        padding: const EdgeInsets.only(bottom: YueSpacing.sm),
        child: Text(text,
            style: YueTypography.caption.copyWith(
              color: YueColors.textPrimary,
              height: 1.7,
            )),
      ),
      subSection: (sub) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: _buildSubSection(sub),
      ),
    );
  }

  List<Widget> _buildSubSection(LegalSubSection sub) {
    return [
      if (sub.title.isNotEmpty)
        Padding(
          padding: const EdgeInsets.only(top: YueSpacing.md, bottom: YueSpacing.xs),
          child: Text(sub.title,
              style: YueTypography.caption.copyWith(
                fontWeight: FontWeight.w600,
                color: YueColors.textPrimary,
              )),
        ),
      for (final bullet in sub.bullets)
        Padding(
          padding: const EdgeInsets.only(left: YueSpacing.lg, bottom: YueSpacing.xs),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('• ', style: YueTypography.caption.copyWith(color: YueColors.textPrimary)),
              Expanded(
                child: Text(bullet,
                    style: YueTypography.caption.copyWith(
                      color: YueColors.textPrimary,
                      height: 1.7,
                    )),
              ),
            ],
          ),
        ),
    ];
  }
}

