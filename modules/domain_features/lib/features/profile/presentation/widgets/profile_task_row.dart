import 'package:cc_sdk_ui/export_cc_sdk_ui.dart';
import 'package:easy_localization/easy_localization.dart' as el;
import 'package:flutter/material.dart';
import 'package:message/export_message.dart';

/// One onboarding step inside [ProfileTaskSheet]: its icon, what it is, and
/// either "done" or the button that goes there. Nothing else — the list reads
/// at a glance, and the step itself explains the rest. The current step's
/// button is filled.
class ProfileTaskRow extends StatelessWidget {
  const ProfileTaskRow({
    super.key,
    required this.taskId,
    required this.hasDone,
    required this.hasCurrent,
    required this.onOpen,
  });

  final String taskId;
  final bool hasDone;
  final bool hasCurrent;
  final VoidCallback onOpen;

  /// Icon and title key of each step.
  static const Map<String, (IconData, String)> tasks = {
    'birth_year': (Icons.cake_rounded, PrjLocaleKeys.guideline_task_birth_year),
    'categories': (Icons.tune_rounded, PrjLocaleKeys.guideline_task_categories),
    'wallet_balance': (
      Icons.account_balance_wallet_rounded,
      PrjLocaleKeys.guideline_task_wallet_balance,
    ),
    'budget_limit': (
      Icons.pie_chart_rounded,
      PrjLocaleKeys.guideline_task_budget_limit,
    ),
    'min_living': (Icons.bolt_rounded, PrjLocaleKeys.guideline_task_min_living),
    'first_transaction': (
      Icons.receipt_long_outlined,
      PrjLocaleKeys.guideline_task_first_transaction,
    ),
    'investment': (
      Icons.trending_up_rounded,
      PrjLocaleKeys.guideline_task_investment,
    ),
    'liability': (
      Icons.handshake_rounded,
      PrjLocaleKeys.guideline_task_liability,
    ),
  };

  @override
  Widget build(BuildContext context) {
    final task = tasks[taskId];
    if (task == null) return const SizedBox.shrink();
    final (icon, title) = task;
    final scheme = context.ccColorScheme;

    return CcBouncing(
      onTap: hasDone ? null : onOpen,
      child: CcSymmetricPadding(
        vertical: CcPaddingParams.SPACE_SM,
        child: Row(
          children: [
            CcPackIcon(
              icon,
              size: context.respIconSize(baseSize: 28),
              color: scheme.primary,
            ),
            const CcSpaceMD(),
            Expanded(
              child: CcText(
                el.tr(title),
                textStyle: context.ccTextTheme.bodyMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                  color: scheme.onSurface,
                ),
                maxLines: 2,
              ),
            ),
            const CcSpaceSM(),
            hasDone ? _buildDone(context) : _buildAction(context),
          ],
        ),
      ),
    );
  }

  /// A check icon, not a "✓" character: not every font has that glyph.
  Widget _buildDone(BuildContext context) {
    final color = context.ccColorScheme.primary;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        CcPackIcon(
          Icons.check_rounded,
          size: context.respIconSize(baseSize: 16),
          color: color,
        ),
        // A style's artwork fills its icon box, so the gap has to clear it.
        const CcSpaceSM(),
        Text(
          el.tr(PrjLocaleKeys.guideline_task_done),
          style: context.ccTextTheme.labelMedium?.copyWith(
            color: color,
            fontWeight: CcTypographyParams.bold,
          ),
        ),
      ],
    );
  }

  Widget _buildAction(BuildContext context) {
    final scheme = context.ccColorScheme;

    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: context.respPadding(CcPaddingParams.SPACE_MD),
        vertical: context.respPadding(CcPaddingParams.SPACE_SM),
      ),
      decoration: BoxDecoration(
        color: hasCurrent ? scheme.primary : null,
        borderRadius: context.brLg,
        border: Border.all(color: scheme.primary),
      ),
      child: Text(
        el.tr(PrjLocaleKeys.guideline_task_action),
        style: context.ccTextTheme.labelMedium?.copyWith(
          color: hasCurrent ? scheme.onPrimary : scheme.primary,
          fontWeight: CcTypographyParams.bold,
        ),
      ),
    );
  }
}
