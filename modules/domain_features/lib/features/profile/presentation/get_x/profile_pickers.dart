import 'package:cc_sdk_ui/export_cc_sdk_ui.dart';
import 'package:easy_localization/easy_localization.dart' as el;
import 'package:flutter/material.dart';
import 'package:message/export_message.dart';

import '../../../../core/constant/currency_constants.dart';
import '../../../category/export_category.dart';
import '../helper/profile_display_text.dart';
import '../helper/profile_routes.dart';
import '../helper/profile_sheets.dart';
import '../widgets/currency_convert_sheet.dart';
import 'profile_controller.dart';

/// The picker sheets of the Profile screen (appearance, birth year, audit day,
/// name, language, currency) and the category settings entry.
extension ProfilePickers on ProfileController {
  /// Theme mode and app style, picked together.
  Future<void> pickAppearance(BuildContext context) async {
    final picked = await ProfileSheets.appearance(
      context,
      mode: theme.themeMode,
      style: theme.style,
    );
    if (picked == null) return;
    await theme.setThemeMode(picked.mode);
    await theme.setStyle(picked.style);
  }

  Future<void> pickBirthYear(BuildContext context) async {
    final picked = await ProfileSheets.birthYear(
      context,
      settings.value.birthYear,
    );

    if (picked != null && CategorySeed.ageGroup(picked) != null) {
      await setBirthYear(picked);
      await onboarding.applyBirthYear(
        picked,
        hasCustomizedCategories: settings.value.hasCustomizedCategories,
      );
    }
  }

  Future<void> pickWeeklyAuditDay(BuildContext context) async {
    final picked = await ProfileSheets.weeklyAuditDay(
      context,
      settings.value.weeklyAuditDayIndex,
    );
    if (picked != null) await setWeeklyAuditDay(picked);
  }

  /// Guests have no Firebase account to update — the edit affordance is
  /// hidden for them in [ProfileHeader], but guard here too.
  Future<void> pickDisplayName(BuildContext context) async {
    if (!hasLoggedIn) return;

    final name = await ProfileSheets.displayName(
      context,
      ProfileDisplayText.fullName(user.value),
    );
    if (name == null) return;

    final result = await account.updateDisplayName(name);
    result.when(
      // authStateChanges() won't re-emit for a profile-only update, so apply
      // the refreshed entity directly rather than waiting on the stream.
      (updatedUser) {
        user.value = updatedUser;
        if (context.mounted) {
          CcSnackBarHelper.showSuccessSnackBar(
            context: context,
            message: el.tr(PrjLocaleKeys.profile_display_name_updated),
          );
        }
      },
      (error) {
        if (context.mounted) {
          CcSnackBarHelper.showErrorSnackBar(
            context: context,
            message: error.message,
          );
        }
      },
    );
  }

  Future<void> pickLanguage(BuildContext context) =>
      ProfileSheets.language(context);

  Future<void> pickCurrency(BuildContext context) async {
    final picked = await ProfileSheets.currency(
      context,
      settings.value.currencyCode,
    );
    final current = settings.value.currencyCode;
    if (picked != null && picked != current) {
      // The whole book is converted into the new currency (see
      // BookCurrencyAligner), so ask first.
      if (!context.mounted) return;
      final confirmed = await CurrencyConvertSheet.show(
        context,
        from: current,
        to: picked,
      );
      if (!confirmed) return;
      await saveSettings(
        settings.value.copyWith(
          currencyCode: picked,
          currencySelectionSource: CurrencySelectionSources.userSelected,
        ),
      );
      await reloadSettings();
      CurrencyConstants.onCurrencyChanged.value++;
    }
  }

  /// Linking an account or phone opens the login screen.
  void handleLinkAccountTap(BuildContext context) => account.openLogin(context);

  void handlePhoneLinkTap(BuildContext context) => account.openLogin(context);

  /// Only guests are sent to login from the avatar.
  void handleAvatarTap(BuildContext context) {
    if (!hasLoggedIn) account.openLogin(context);
  }

  Future<void> navigateToCategorySettings(BuildContext context) async {
    if (settings.value.birthYear == null) {
      await pickBirthYear(context);
      if (settings.value.birthYear == null) return;
    }
    if (!context.mounted) return;

    onboarding.completeCategoriesTask();

    ProfileRoutes.categorySettings(context);
  }
}
