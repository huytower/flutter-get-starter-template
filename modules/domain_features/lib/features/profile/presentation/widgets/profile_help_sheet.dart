import 'package:cc_sdk_ui/export_cc_sdk_ui.dart';
import 'package:easy_localization/easy_localization.dart' as el;
import 'package:flutter/material.dart';
import 'package:message/export_message.dart';

import '../helper/profile_help_action.dart';

/// Bottom sheet behind Profile's "view more" row: the help and legal entries.
/// Returns the tapped entry, or null when dismissed; the caller runs it.
///
/// ```dart
/// final action = await ProfileHelpSheet.show(context);
/// ```
class ProfileHelpSheet extends StatelessWidget {
  const ProfileHelpSheet({super.key, this.showRateApp = true});

  final bool showRateApp;

  static Future<ProfileHelpAction?> show(
    BuildContext context, {
    bool showRateApp = true,
  }) => CcAdaptiveBottomSheet.show<ProfileHelpAction>(
    context: context,
    builder: (_) => ProfileHelpSheet(showRateApp: showRateApp),
  );

  @override
  Widget build(BuildContext context) {
    return CcPickerSheetFrame(
      title: el.tr(PrjLocaleKeys.profile_view_more),
      icon: Icons.info_outline_rounded,
      body: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final action in ProfileHelpAction.values)
            if (showRateApp || action != ProfileHelpAction.rateApp)
              _buildTile(context, action),
        ],
      ),
    );
  }

  Widget _buildTile(BuildContext context, ProfileHelpAction action) {
    final (icon, label, subtitle) = switch (action) {
      ProfileHelpAction.tutorial => (
        Icons.play_circle_outline_rounded,
        PrjLocaleKeys.profile_view_tutorial,
        PrjLocaleKeys.profile_view_tutorial_subtitle,
      ),
      ProfileHelpAction.terms => (
        Icons.description_rounded,
        PrjLocaleKeys.profile_terms,
        PrjLocaleKeys.profile_terms_subtitle,
      ),
      ProfileHelpAction.privacyPolicy => (
        Icons.privacy_tip_rounded,
        PrjLocaleKeys.profile_privacy_policy,
        PrjLocaleKeys.profile_privacy_policy_subtitle,
      ),
      ProfileHelpAction.rateApp => (
        Icons.star_rate_rounded,
        PrjLocaleKeys.profile_rate_app,
        PrjLocaleKeys.profile_rate_app_subtitle,
      ),
    };

    return CcSettingsTile(
      icon: icon,
      label: el.tr(label),
      subtitle: el.tr(subtitle),
      onTap: () => Navigator.of(context).pop(action),
    );
  }
}
