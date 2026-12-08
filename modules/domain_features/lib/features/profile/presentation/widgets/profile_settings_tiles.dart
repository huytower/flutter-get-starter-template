import 'package:cc_micro_features/export_micro_features.dart'
    show AppRatingSheet;
import 'package:cc_sdk_ui/export_cc_sdk_ui.dart';
import 'package:easy_localization/easy_localization.dart' as el;
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:message/export_message.dart';

import '../../../guideline/export_guideline.dart';
import '../../domain/entities/profile_settings_group.dart';
import '../get_x/profile_controller.dart';
import '../helper/profile_review_options.dart';
import 'app_style_picker_sheet.dart';
import 'profile_switch_tile.dart';
import 'theme_mode_picker_sheet.dart';

/// The settings rows of each group on the profile page.
class ProfileSettingsTiles {
  const ProfileSettingsTiles(this.controller);

  final ProfileController controller;

  List<Widget> of(BuildContext context, ProfileSettingsGroup group) =>
      switch (group) {
        ProfileSettingsGroup.personal => _personal(context),
        ProfileSettingsGroup.features => _features(context),
        ProfileSettingsGroup.preferences => _preferences(context),
        ProfileSettingsGroup.help => _help(context),
      };

  List<Widget> _personal(BuildContext context) {
    return [
      Obx(
        () => _withGuidelineHint(
          context,
          'categories',
          CcSettingsTile(
            icon: Icons.tune_rounded,
            label: el.tr(PrjLocaleKeys.category_settings_title),
            subtitle: el.tr(PrjLocaleKeys.category_settings_subtitle),
            onTap: () => controller.navigateToCategorySettings(context),
            badge: _guidelineDot(context, 'categories'),
          ),
        ),
      ),
      Obx(
        () => _withGuidelineHint(
          context,
          'birth_year',
          CcSettingsTile(
            icon: Icons.cake_rounded,
            label: el.tr(PrjLocaleKeys.profile_birth_year),
            subtitle: el.tr(PrjLocaleKeys.profile_birth_year_subtitle),
            trailingLabel:
                controller.settings.value.birthYear?.toString() ??
                el.tr(PrjLocaleKeys.common_not_set),
            onTap: () => controller.pickBirthYear(context),
            badge: _guidelineDot(context, 'birth_year'),
          ),
        ),
      ),
      Obx(
        () => CcSettingsTile(
          icon: Icons.calendar_today_rounded,
          label: el.tr(PrjLocaleKeys.profile_weekly_audit_day),
          subtitle: el.tr(PrjLocaleKeys.profile_weekly_audit_day_subtitle),
          trailingLabel: controller.weeklyAuditDayName,
          onTap: () => controller.pickWeeklyAuditDay(context),
        ),
      ),
    ];
  }

  /// The pulsing dot of [taskId] on its row while it is the current step.
  /// Its text goes under the row (see [_withGuidelineHint]).
  Widget? _guidelineDot(BuildContext context, String taskId) =>
      controller.guideline.hasTaskActive(taskId)
      ? PrjGuidelineBadge(size: context.respDim(6), forceHideLabel: true)
      : null;

  /// [tile] with the hint of [taskId] under it, not on top of it, so the hint
  /// never covers the row's value.
  Widget _withGuidelineHint(BuildContext context, String taskId, Widget tile) {
    final guideline = controller.guideline;
    if (!guideline.hasTaskActive(taskId) || guideline.hasDescriptionHidden) {
      return tile;
    }
    final side = context.respPadding(CcPaddingParams.SPACE_LG);
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        tile,
        Padding(
          padding: EdgeInsets.fromLTRB(side, 0, side, side),
          child: GuidelineHintBubble(
            text: guideline.bannerDescription,
            color: guideline.currentColor,
            onClose: () => guideline.hasDescriptionHidden = true,
          ),
        ),
      ],
    );
  }

  List<Widget> _features(BuildContext context) {
    return [
      Obx(
        () => ProfileSwitchTile(
          icon: Icons.lock_open_rounded,
          label: el.tr(PrjLocaleKeys.profile_force_full_access),
          subtitle: el.tr(PrjLocaleKeys.profile_force_full_access_subtitle),
          value: controller.settings.value.hasVipSwitch,
          onChanged: (value) => controller.toggleFullAccess(context, value),
        ),
      ),
      Obx(
        () => ProfileSwitchTile(
          icon: Icons.auto_awesome_rounded,
          label: el.tr(PrjLocaleKeys.profile_ai_sharing),
          subtitle: el.tr(PrjLocaleKeys.profile_ai_sharing_subtitle),
          value: controller.aiSharingEnabled.value,
          onChanged: (value) => controller.toggleAiSharing(context, value),
        ),
      ),
    ];
  }

  List<Widget> _preferences(BuildContext context) {
    return [
      CcSettingsTile(
        icon: Icons.language_rounded,
        label: el.tr(PrjLocaleKeys.settings_language),
        subtitle: el.tr(PrjLocaleKeys.profile_language_subtitle),
        trailingLabel: controller.currentLanguageName(context),
        onTap: () => controller.pickLanguage(context),
      ),
      Obx(
        () => CcSettingsTile(
          icon: Icons.attach_money_rounded,
          label: el.tr(PrjLocaleKeys.profile_currency),
          subtitle: el.tr(PrjLocaleKeys.profile_currency_subtitle),
          trailingLabel: controller.settings.value.currencyCode,
          onTap: () => controller.pickCurrency(context),
        ),
      ),
      ListenableBuilder(
        listenable: controller.theme,
        builder: (context, _) => CcSettingsTile(
          icon: ThemeModePickerSheet.iconOf(controller.theme.themeMode),
          label: el.tr(PrjLocaleKeys.settings_theme),
          subtitle: el.tr(PrjLocaleKeys.profile_theme_subtitle),
          trailingLabel: ThemeModePickerSheet.labelOf(
            controller.theme.themeMode,
          ),
          onTap: () => controller.pickThemeMode(context),
        ),
      ),
      ListenableBuilder(
        listenable: controller.theme,
        builder: (context, _) => CcSettingsTile(
          icon: AppStylePickerSheet.iconOf(controller.theme.style),
          label: el.tr(PrjLocaleKeys.settings_app_style),
          subtitle: el.tr(PrjLocaleKeys.profile_app_style_subtitle),
          trailingLabel: AppStylePickerSheet.labelOf(controller.theme.style),
          onTap: () => controller.pickAppStyle(context),
        ),
      ),
      Obx(
        () => ProfileSwitchTile(
          icon: Icons.notifications_rounded,
          label: el.tr(PrjLocaleKeys.profile_reminder),
          subtitle: el.tr(PrjLocaleKeys.profile_reminder_subtitle),
          value: controller.settings.value.reminderEnabled,
          onChanged: controller.toggleReminder,
        ),
      ),
    ];
  }

  List<Widget> _help(BuildContext context) {
    final guideline = controller.guideline;

    return [
      CcSettingsTile(
        icon: Icons.play_circle_outline_rounded,
        label: el.tr(PrjLocaleKeys.profile_view_tutorial),
        subtitle: el.tr(PrjLocaleKeys.profile_view_tutorial_subtitle),
        onTap: () {
          final count = guideline.completedTasks.length;
          final desc = el.tr(
            PrjLocaleKeys.guideline_reset_confirm_desc,
            namedArgs: {'count': count.toString()},
          );
          CcDialogHelper.showMessageBottomSheet(
            context: context,
            icon: Icons.play_circle_outline_rounded,
            title: el.tr(PrjLocaleKeys.profile_view_tutorial),
            content: desc,
            confirmText: el.tr(PrjLocaleKeys.guideline_reset_confirm_agree),
            cancelText: el.tr(PrjLocaleKeys.guideline_reset_confirm_cancel),
            onConfirm: () => guideline.resetGuideline(),
          );
        },
      ),
      CcSettingsTile(
        icon: Icons.description_rounded,
        label: el.tr(PrjLocaleKeys.profile_terms),
        subtitle: el.tr(PrjLocaleKeys.profile_terms_subtitle),
        onTap: () => controller.navigateToTerms(context),
      ),
      CcSettingsTile(
        icon: Icons.privacy_tip_rounded,
        label: el.tr(PrjLocaleKeys.profile_privacy_policy),
        subtitle: el.tr(PrjLocaleKeys.profile_privacy_policy_subtitle),
        onTap: () => controller.navigateToPrivacyPolicy(context),
      ),
      CcSettingsTile(
        icon: Icons.star_rate_rounded,
        label: el.tr(PrjLocaleKeys.profile_rate_app),
        subtitle: el.tr(PrjLocaleKeys.profile_rate_app_subtitle),
        onTap: () => AppRatingSheet.show(
          context,
          feedbackReporter: controller.feedbackReporter,
          options: ProfileReviewOptions.current(),
        ),
      ),
    ];
  }
}
