import 'package:cc_sdk_ui/export_cc_sdk_ui.dart';
import 'package:easy_localization/easy_localization.dart' as el;
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:message/export_message.dart';

import '../../../../core/contracts/guideline_provider.dart';
import 'profile_task_sheet.dart';

/// One row on the profile page: how many onboarding steps are done. Tapping it
/// opens [ProfileTaskSheet] with the steps themselves, and each pending one
/// goes straight to where it is done. The row is gone once every step is.
class ProfileTaskCard extends StatelessWidget {
  const ProfileTaskCard({
    super.key,
    required this.guideline,
    required this.onOpen,
  });

  final GuidelineProvider guideline;

  /// Called with the id of the step whose button was tapped.
  final ValueChanged<String> onOpen;

  @override
  Widget build(BuildContext context) {
    if (!guideline.hasAvailable) return const SizedBox.shrink();

    return Obx(() {
      final scheme = context.ccColorScheme;
      final ids = guideline.activeTaskIds;
      final doneCount = ids
          .where(guideline.completedTasks.toSet().contains)
          .length;
      if (doneCount == ids.length) return const SizedBox.shrink();

      return Padding(
        padding: EdgeInsets.only(
          bottom: context.respDim(CcPaddingParams.SPACE_MD),
        ),
        child: Semantics(
          button: true,
          child: CcBouncing(
            onTap: () => _openSheet(context),
            child: CcSettingsGroup(
              decoration: BoxDecoration(
                borderRadius: context.brMd,
                border: Border.all(
                  color: scheme.primary.withValues(alpha: 0.18),
                ),
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    scheme.surface,
                    Color.alphaBlend(
                      scheme.primary.withValues(alpha: 0.04),
                      scheme.surface,
                    ),
                    Color.alphaBlend(
                      scheme.primary.withValues(alpha: 0.24),
                      scheme.surface,
                    ),
                  ],
                ),
                boxShadow: context.themedShadow(
                  const CcShadowToken(
                    opacity: 0.12,
                    blur: 14,
                    offset: Offset(3, 4),
                  ),
                  color: scheme.primary,
                ),
              ),
              title: el.tr(PrjLocaleKeys.guideline_tasks_title),
              titleBadge: _buildBadge(context, doneCount, ids.length),
              items: const [],
            ),
          ),
        ),
      );
    });
  }

  Widget _buildBadge(BuildContext context, int doneCount, int total) {
    final scheme = context.ccColorScheme;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          '$doneCount / $total',
          style: context.ccTextTheme.labelLarge?.copyWith(
            color: CcSheetTheme.of(context).accent,
            fontWeight: CcTypographyParams.bold,
          ),
        ),
        // A style's artwork fills its icon box, so the gap has to clear it.
        const CcSpaceSM(),
        CcPackIcon(
          Icons.chevron_right_rounded,
          size: context.respIconSize(baseSize: 20),
          color: scheme.primary,
        ),
      ],
    );
  }

  Future<void> _openSheet(BuildContext context) async {
    final id = await ProfileTaskSheet.show(context, guideline: guideline);
    if (context.mounted && id != null) onOpen(id);
  }
}
