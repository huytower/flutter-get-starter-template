import 'package:cc_sdk_ui/export_cc_sdk_ui.dart';
import 'package:easy_localization/easy_localization.dart' as el;
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:message/export_message.dart';

import '../../../../core/contracts/guideline_provider.dart';
import 'profile_task_row.dart';

/// The onboarding steps with their progress, each pending one with a button
/// that goes straight to where it is done. It starts collapsed (not saved) and
/// is gone once every step is done.
class ProfileTaskCard extends StatefulWidget {
  const ProfileTaskCard({
    super.key,
    required this.guideline,
    required this.onOpen,
  });

  final GuidelineProvider guideline;

  /// Called with the id of the step whose button was tapped.
  final ValueChanged<String> onOpen;

  @override
  State<ProfileTaskCard> createState() => _ProfileTaskCardState();
}

class _ProfileTaskCardState extends State<ProfileTaskCard> {
  bool _hasExpanded = false;

  @override
  Widget build(BuildContext context) {
    final guideline = widget.guideline;
    if (!guideline.hasAvailable) return const SizedBox.shrink();

    return Obx(() {
      final ids = guideline.activeTaskIds;
      final done = guideline.completedTasks.toSet();
      final doneCount = ids.where(done.contains).length;
      if (doneCount == ids.length) return const SizedBox.shrink();

      return Padding(
        padding: EdgeInsets.only(
          bottom: context.respDim(CcPaddingParams.SPACE_MD),
        ),
        child: CcSettingsGroup(
          title: el.tr(PrjLocaleKeys.guideline_tasks_title),
          titleBadge: Text(
            '$doneCount / ${ids.length}',
            style: context.ccTextTheme.labelLarge?.copyWith(
              color: context.ccColorScheme.onSurfaceVariant,
              fontWeight: CcTypographyParams.bold,
            ),
          ),
          collapsed: !_hasExpanded,
          onToggle: () => setState(() => _hasExpanded = !_hasExpanded),
          items: [
            for (final id in ids)
              ProfileTaskRow(
                taskId: id,
                hasDone: done.contains(id),
                hasCurrent: guideline.currentTaskId == id,
                onOpen: () => widget.onOpen(id),
              ),
          ],
        ),
      );
    });
  }
}
