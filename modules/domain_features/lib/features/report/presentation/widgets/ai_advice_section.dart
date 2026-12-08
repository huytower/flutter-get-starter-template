import 'package:cc_sdk_ui/export_cc_sdk_ui.dart';
import 'package:easy_localization/easy_localization.dart' as el;
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:message/export_message.dart';

import '../../../../core/ai/ai_advice_highlight_helper.dart';
import '../../../profile/presentation/widgets/ai_consent_sheet.dart';
import '../../domain/entities/ai_advice_entity.dart';
import '../get_x/report_controller.dart';

class AiAdviceSection extends StatelessWidget {
  final ReportController controller;

  const AiAdviceSection({super.key, required this.controller});

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      if (!controller.userLevel.status.hasVip ||
          !controller.hasDailyTransactions) {
        return const SizedBox.shrink();
      }

      final advice = controller.aiAdvice.value;
      final hasGenerating = controller.hasGeneratingAdvice.value;
      final errorKey = controller.aiAdviceErrorKey.value;

      return _buildConsentLock(
        context,
        _buildCard(context, advice, hasGenerating, errorKey),
      );
    });
  }

  /// The advice sends this month's totals to Gemini, so it stays locked until
  /// the user agrees to share data; tapping the lock asks for it.
  Widget _buildConsentLock(BuildContext context, Widget card) {
    final aiPreferences = controller.aiPreferences;
    return ValueListenableBuilder<bool?>(
      valueListenable: aiPreferences.geminiEnabledListenable,
      builder: (context, hasGeminiEnabled, child) => CcLockOverlay(
        hasLocked: hasGeminiEnabled == false,
        semanticLabel: el.tr(PrjLocaleKeys.profile_ai_consent_title),
        onLockedTap: () => AiConsentSheet.ensure(context, aiPreferences),
        child: child!,
      ),
      child: card,
    );
  }

  Widget _buildCard(
    BuildContext context,
    AiAdviceEntity? advice,
    bool hasGenerating,
    String? errorKey,
  ) {
    return Container(
      padding: EdgeInsets.all(context.respDim(12)),
      decoration: BoxDecoration(
        color: context.ccStatusColors.info.withValues(alpha: 0.1),
        borderRadius: context.brLg,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildTitleRow(context),
          const CcSpaceSM(),
          if (hasGenerating)
            _buildLoadingBody(context)
          else if (advice != null)
            _buildAdviceBody(context, advice)
          else
            _buildEmptyBody(context),
          if (errorKey != null) ...[
            const CcSpaceXS(),
            CcText(
              el.tr(errorKey),
              textStyle: context.ccTextTheme.bodySmall?.copyWith(
                color: context.ccColorScheme.error,
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildTitleRow(BuildContext context) {
    return Row(
      children: [
        CcPackIcon(
          Icons.auto_awesome,
          size: context.respIconSize(baseSize: 16),
          color: context.ccStatusColors.info,
        ),
        const CcSpaceXS(),
        CcText(
          el.tr(PrjLocaleKeys.report_ai_advice_title),
          textStyle: context.ccTextTheme.titleSmall?.copyWith(
            fontWeight: CcTypographyParams.bold,
            color: context.ccStatusColors.info,
          ),
        ),
      ],
    );
  }

  Widget _buildEmptyBody(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        CcText(
          el.tr(PrjLocaleKeys.report_ai_advice_empty_body),
          textStyle: context.ccTextTheme.bodySmall?.copyWith(
            color: context.ccColorScheme.onSurfaceVariant,
          ),
        ),
        const CcSpaceSM(),
        ElevatedButton.icon(
          onPressed: () => controller.generateAiAdvice(context),
          style: ElevatedButton.styleFrom(
            backgroundColor: context.ccColorScheme.primary,
            shape: RoundedRectangleBorder(borderRadius: context.brMd),
          ),
          icon: CcPackIcon(
            Icons.auto_awesome,
            size: context.respIconSize(baseSize: 16),
            color: context.ccColorScheme.onPrimary,
          ),
          label: CcText(
            el.tr(PrjLocaleKeys.report_ai_advice_generate_cta),
            textStyle: context.ccTextTheme.labelMedium?.copyWith(
              color: context.ccColorScheme.onPrimary,
              fontWeight: CcTypographyParams.semiBold,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildLoadingBody(BuildContext context) {
    return Row(
      children: [
        SizedBox(
          width: context.respDim(16),
          height: context.respDim(16),
          child: CircularProgressIndicator(
            strokeWidth: 2,
            valueColor: AlwaysStoppedAnimation<Color>(
              context.ccStatusColors.info,
            ),
          ),
        ),
        const CcSpaceXS(),
        CcText(
          el.tr(PrjLocaleKeys.report_ai_advice_loading),
          textStyle: context.ccTextTheme.bodySmall?.copyWith(
            color: context.ccColorScheme.onSurfaceVariant,
          ),
        ),
      ],
    );
  }

  Widget _buildAdviceBody(BuildContext context, AiAdviceEntity advice) {
    final sections = advice.sections;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (var i = 0; i < sections.length; i++) ...[
          _buildSectionCard(context, sections[i]),
          if (i < sections.length - 1) const CcSpaceXS(),
        ],
      ],
    );
  }

  Widget _buildSectionCard(BuildContext context, AiAdviceSectionItem section) {
    final color = _statusColor(context, section.status);

    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(context.respDim(10)),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: context.brMd,
        border: Border.all(color: color.withValues(alpha: 0.15)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CcPackIcon(
            _statusIcon(section.status),
            size: context.respIconSize(baseSize: 16),
            color: color,
          ),
          const CcSpaceXS(),
          Expanded(child: _buildSectionText(context, section, color)),
        ],
      ),
    );
  }

  Widget _buildSectionText(
    BuildContext context,
    AiAdviceSectionItem section,
    Color color,
  ) {
    final baseStyle = context.ccTextTheme.bodySmall?.copyWith(
      color: context.ccColorScheme.onSurface,
    );
    final highlightStyle = baseStyle?.copyWith(
      color: color,
      fontWeight: CcTypographyParams.bold,
    );

    return CcTextSpans([
      for (final segment in splitAiAdviceHighlights(
        section.text,
        section.highlights,
      ))
        TextSpan(
          text: segment.text,
          style: segment.isHighlighted ? highlightStyle : baseStyle,
        ),
    ]);
  }

  Color _statusColor(BuildContext context, AiAdviceSectionStatus status) {
    switch (status) {
      case AiAdviceSectionStatus.good:
        return context.ccStatusColors.success;
      case AiAdviceSectionStatus.normal:
        return context.ccStatusColors.info;
      case AiAdviceSectionStatus.bad:
        return context.ccColorScheme.error;
    }
  }

  IconData _statusIcon(AiAdviceSectionStatus status) {
    switch (status) {
      case AiAdviceSectionStatus.good:
        return Icons.check_circle_outline_rounded;
      case AiAdviceSectionStatus.normal:
        return Icons.info_outline_rounded;
      case AiAdviceSectionStatus.bad:
        return Icons.warning_amber_rounded;
    }
  }
}
