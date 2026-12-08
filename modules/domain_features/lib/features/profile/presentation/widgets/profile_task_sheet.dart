import 'package:cc_sdk_ui/export_cc_sdk_ui.dart';
import 'package:easy_localization/easy_localization.dart' as el;
import 'package:flutter/material.dart';
import 'package:message/export_message.dart';

import '../../../../core/contracts/guideline_provider.dart';
import 'profile_task_row.dart';

/// The onboarding steps, one line each: icon, what it is, and either "done" or
/// the button that goes straight to where it is done.
///
/// Returns the id of the step whose button was tapped, or null when the sheet
/// was closed — the caller does the navigating, once the sheet is gone.
///
/// ```dart
/// final id = await ProfileTaskSheet.show(context, guideline: guideline);
/// if (id != null) openStep(id);
/// ```
class ProfileTaskSheet extends StatelessWidget {
  const ProfileTaskSheet({super.key, required this.guideline});

  final GuidelineProvider guideline;

  static Future<String?> show(
    BuildContext context, {
    required GuidelineProvider guideline,
  }) {
    return CcAdaptiveBottomSheet.show<String>(
      context: context,
      builder: (_) => ProfileTaskSheet(guideline: guideline),
    );
  }

  @override
  Widget build(BuildContext context) {
    final ids = guideline.activeTaskIds;
    final done = guideline.completedTasks.toSet();
    final doneCount = ids.where(done.contains).length;

    return CcPickerSheetFrame(
      title: el.tr(PrjLocaleKeys.guideline_tasks_title),
      icon: Icons.task_alt_rounded,
      headerTrailing: Text(
        '$doneCount / ${ids.length}',
        style: context.ccTextTheme.labelLarge?.copyWith(
          color: context.ccColorScheme.onSurfaceVariant,
          fontWeight: CcTypographyParams.bold,
        ),
      ),
      body: CcSymmetricPadding(
        horizontal: CcPaddingParams.PAGE_MD,
        vertical: CcPaddingParams.SPACE_SM,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final id in ids)
              ProfileTaskRow(
                taskId: id,
                hasDone: done.contains(id),
                hasCurrent: guideline.currentTaskId == id,
                onOpen: () => Navigator.of(context).pop(id),
              ),
          ],
        ),
      ),
    );
  }
}
