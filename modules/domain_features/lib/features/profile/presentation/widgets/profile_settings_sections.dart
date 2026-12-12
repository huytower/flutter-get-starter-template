import 'package:cc_sdk_ui/export_cc_sdk_ui.dart';
import 'package:easy_localization/easy_localization.dart' as el;
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:message/export_message.dart';
import 'package:theme/export_theme.dart';

import '../../../guideline/export_guideline.dart';
import '../../domain/entities/profile_settings_group.dart';
import '../get_x/profile_controller.dart';
import '../get_x/profile_groups_controller.dart';
import 'profile_settings_tiles.dart';

/// The profile settings as one collapsible card per group, then the single
/// "view more" row, in one column or flowing across [columns].
class ProfileSettingsSections extends StatelessWidget {
  const ProfileSettingsSections({
    super.key,
    required this.controller,
    required this.groups,
    this.columns = 1,
  });

  final ProfileController controller;
  final ProfileGroupsController groups;
  final int columns;

  /// Guideline tasks done through a row of a group.
  static const Map<ProfileSettingsGroup, List<String>> _guidelineTasks = {
    ProfileSettingsGroup.personal: ['categories', 'birth_year'],
  };

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final sections = Obx(() {
      if (!groups.hasLoaded.value) return const SizedBox.shrink();
      return CcMultiColumn(
        columns: columns,
        rowGap: context.respPadding(CcPaddingParams.SPACE_MD),
        children: [
          for (final group in ProfileSettingsGroup.values) _buildGroup(group),
          Builder(
            builder: (context) => CcSettingsGroup(
              items: [ProfileSettingsTiles(controller).viewMore(context)],
            ),
          ),
        ],
      );
    });
    if (theme.brightness != Brightness.dark) return sections;
    return Theme(
      data: theme.copyWith(
        colorScheme: scheme.copyWith(
          surface: Color.alphaBlend(
            scheme.pageCardSurface(scheme.surface),
            PrjColors.darkPageLower,
          ),
        ),
      ),
      child: sections,
    );
  }

  Widget _buildGroup(ProfileSettingsGroup group) {
    return Builder(
      key: ValueKey(group),
      builder: (context) => Obx(() {
        final collapsed = groups.hasCollapsed(group);
        // A collapsed group hides the badge on its row, so the header shows
        // one instead.
        final hasHiddenTask =
            collapsed &&
            (_guidelineTasks[group]?.any(controller.guideline.hasTaskActive) ??
                false);
        void toggle() => groups.toggle(group);

        return CcSettingsGroup(
          title: _title(group),
          titleBadge: hasHiddenTask
              ? PrjGuidelineBadge(
                  size: context.respDim(6),
                  forceHideLabel: true,
                  onTap: toggle,
                )
              : null,
          collapsed: collapsed,
          onToggle: toggle,
          items: ProfileSettingsTiles(controller).of(context, group),
        );
      }),
    );
  }

  String _title(ProfileSettingsGroup group) => el.tr(switch (group) {
    ProfileSettingsGroup.personal => PrjLocaleKeys.profile_group_personal,
    ProfileSettingsGroup.features => PrjLocaleKeys.profile_group_features,
    ProfileSettingsGroup.preferences => PrjLocaleKeys.profile_group_preferences,
  });
}
