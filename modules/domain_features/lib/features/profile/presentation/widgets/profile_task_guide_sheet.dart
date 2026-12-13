import 'package:cc_sdk_ui/export_cc_sdk_ui.dart';
import 'package:easy_localization/easy_localization.dart' as el;
import 'package:flutter/material.dart';
import 'package:lottie/lottie.dart';
import 'package:message/export_message.dart';
import 'package:theme/export_theme.dart';

/// A short walkthrough shown before handing the task to its existing flow.
class ProfileTaskGuideSheet extends StatelessWidget {
  const ProfileTaskGuideSheet._(this.asset, this.titleKey, this.descriptionKey);

  static const double _touchTarget = 44;

  static ProfileTaskGuideSheet? forTask(String taskId) => switch (taskId) {
    'first_transaction' => const ProfileTaskGuideSheet._(
      'assets/lottie/first_expense_guide.json',
      PrjLocaleKeys.guideline_task_first_transaction,
      PrjLocaleKeys.guideline_guide_first_expense,
    ),
    'investment' => const ProfileTaskGuideSheet._(
      'assets/lottie/first_investment_guide.json',
      PrjLocaleKeys.guideline_task_investment,
      PrjLocaleKeys.guideline_guide_first_investment,
    ),
    _ => null,
  };

  final String asset;
  final String titleKey;
  final String descriptionKey;

  @override
  Widget build(BuildContext context) {
    final scheme = context.ccColorScheme;
    final radius = context.brDialog;
    final hasShortWindow =
        context.windowHeightClass == CcWindowHeightClass.compact;
    final bottomInset =
        CcSheetFlushBottom.insetOf(context) ??
        MediaQuery.paddingOf(context).bottom;

    return Padding(
      padding: EdgeInsets.only(
        top: context.respDim(
          hasShortWindow ? CcPaddingParams.SPACE_SM : CcPaddingParams.SPACE_XL,
        ),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.only(
          topLeft: radius.topLeft,
          topRight: radius.topRight,
        ),
        child: Material(
          color: scheme.surface,
          child: Column(
            children: [
              Expanded(child: _buildAnimation(context)),
              Padding(
                padding: EdgeInsets.symmetric(
                  horizontal: context.respDim(CcPaddingParams.PAGE_MD),
                  vertical: context.respDim(CcPaddingParams.SPACE_MD),
                ),
                child: _buildActions(context),
              ),
              SizedBox(height: bottomInset),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildAnimation(BuildContext context) {
    final scheme = context.ccColorScheme;
    final inset = context.respDim(CcPaddingParams.SPACE_SM);
    return ColoredBox(
      color: scheme.surfaceContainerLow,
      child: Stack(
        fit: StackFit.expand,
        children: [
          ExcludeSemantics(
            child: Lottie.asset(
              asset,
              fit: BoxFit.contain,
              repeat: false,
              animate: !MediaQuery.disableAnimationsOf(context),
              backgroundLoading: true,
              errorBuilder: (_, _, _) => const SizedBox.shrink(),
            ),
          ),
          PositionedDirectional(
            start: inset,
            top: inset,
            child: Tooltip(
              message: MaterialLocalizations.of(context).closeButtonTooltip,
              child: Semantics(
                button: true,
                child: CcCloseButton.simple(
                  width: _touchTarget,
                  height: _touchTarget,
                  backgroundColor: scheme.surface,
                  onTap: () => _dismiss(context),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildActions(BuildContext context) {
    final scheme = context.ccColorScheme;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          header: true,
          child: Text(
            el.tr(titleKey),
            style: context.ccTextTheme.titleMedium?.copyWith(
              fontWeight: context.popWeight(CcTypographyParams.bold),
            ),
          ),
        ),
        const CcSpaceXS(),
        Text(
          el.tr(descriptionKey),
          style: context.ccTextTheme.bodySmall?.copyWith(
            color: scheme.onSurfaceVariant,
          ),
        ),
        const CcSpaceSM(),
        FilledButton(
          style: FilledButton.styleFrom(
            backgroundColor: context.expenseAccent,
            foregroundColor: scheme.onPrimary,
            minimumSize: const Size(0, _touchTarget),
            shape: RoundedRectangleBorder(borderRadius: context.brPill),
            textStyle: context.ccTextTheme.labelLarge,
            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
          ),
          onPressed: () => _dismiss(context, confirmed: true),
          child: Text(el.tr(PrjLocaleKeys.guideline_task_action)),
        ),
      ],
    );
  }

  void _dismiss(BuildContext context, {bool? confirmed}) {
    if (ModalRoute.isCurrentOf(context) == true) {
      Navigator.of(context).pop(confirmed);
    }
  }
}
