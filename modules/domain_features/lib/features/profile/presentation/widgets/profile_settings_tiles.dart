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
import 'profile_switch_tile.dart';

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
    final guideline = controller.guideline;

    return [
      Obx(
        () => CcSettingsTile(
          icon: Icons.tune_rounded,
          label: el.tr(PrjLocaleKeys.category_settings_title),
          subtitle: el.tr(PrjLocaleKeys.category_settings_subtitle),
          onTap: () => controller.navigateToCategorySettings(context),
          badge: guideline.hasTaskActive('categories')
              ? PrjGuidelineBadge(
                  size: context.respDim(8),
                  label: guideline.bannerDescription,
                  growRight: false,
                  labelAbove: false,
                )
              : null,
        ),
      ),
      Obx(
        () => CcSettingsTile(
          icon: Icons.cake_rounded,
          label: el.tr(PrjLocaleKeys.profile_birth_year),
          subtitle: el.tr(PrjLocaleKeys.profile_birth_year_subtitle),
          trailingLabel:
              controller.settings.value.birthYear?.toString() ??
              el.tr(PrjLocaleKeys.common_not_set),
          onTap: () => controller.pickBirthYear(context),
          badge: guideline.hasTaskActive('birth_year')
              ? PrjGuidelineBadge(
                  size: context.respDim(6),
                  label: guideline.bannerDescription,
                  growRight: false,
                  labelAbove: false,
                )
              : null,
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
      Obx(() {
        final saved = controller.settings.value.hasDarkMode;
        final hasDarkMode =
            saved ??
            (MediaQuery.platformBrightnessOf(context) == Brightness.dark);
        return ProfileSwitchTile(
          icon: Icons.palette_rounded,
          label: hasDarkMode
              ? el.tr(PrjLocaleKeys.settings_theme_dark)
              : el.tr(PrjLocaleKeys.settings_theme_light),
          subtitle: el.tr(PrjLocaleKeys.profile_theme_subtitle),
          value: hasDarkMode,
          onChanged: controller.setThemeMode,
        );
      }),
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
