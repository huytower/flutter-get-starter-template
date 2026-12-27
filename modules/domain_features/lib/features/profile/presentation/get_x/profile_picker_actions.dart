part of 'profile_controller.dart';

extension _ProfilePickerActions on ProfileController {
  Future<void> _doPickBirthYear(BuildContext context) async {
    final picked = await ProfileSheets.birthYear(
      context,
      settings.value.birthYear,
    );

    if (picked != null && CategorySeed.ageGroup(picked) != null) {
      await setBirthYear(picked);
      await _onboarding.applyBirthYear(
        picked,
        hasCustomizedCategories: settings.value.hasCustomizedCategories,
      );
    }
  }

  Future<void> _doPickWeeklyAuditDay(BuildContext context) async {
    final picked = await ProfileSheets.weeklyAuditDay(
      context,
      settings.value.weeklyAuditDayIndex,
    );
    if (picked != null) await setWeeklyAuditDay(picked);
  }

  /// Guests have no Firebase account to update — the edit affordance is
  /// hidden for them in [ProfileHeader], but guard here too.
  Future<void> _doPickDisplayName(BuildContext context) async {
    if (!hasLoggedIn) return;

    final name = await ProfileSheets.displayName(
      context,
      ProfileDisplayText.fullName(user.value),
    );
    if (name == null) return;

    final result = await _account.updateDisplayName(name);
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

  Future<void> _doPickCurrency(BuildContext context) async {
    final epoch = _interactionEpoch;
    final picked = await ProfileSheets.currency(
      context,
      settings.value.currencyCode,
      _settingsActions.currencySelection,
      displayOnly: syncService.hasLockedBookCurrency,
    );
    if (epoch != _interactionEpoch) return;
    final current = settings.value.currencyCode;
    if (picked != null && picked != current) {
      if (syncService.hasLockedBookCurrency) {
        await syncService.selectDisplayCurrency(picked);
        return;
      }
      // The whole book is converted into the new currency (see
      // BookCurrencyAligner), so ask first.
      if (!context.mounted) return;
      final confirmed = await CurrencyConvertSheet.show(
        context,
        from: current,
        to: picked,
      );
      if (!confirmed || epoch != _interactionEpoch) return;
      try {
        if (await syncService.requestBookCurrency(picked)) {
          await reloadSettings();
          return;
        }
      } catch (_) {
        if (context.mounted) {
          CcSnackBarHelper.showErrorSnackBar(
            context: context,
            message: el.tr(PrjLocaleKeys.financial_commands_invalid),
          );
        }
        return;
      }
      await _save(
        settings.value.copyWith(
          currencyCode: picked,
          currencySelectionSource: CurrencySelectionSources.userSelected,
        ),
      );
      await reloadSettings();
      CurrencyConstants.onCurrencyChanged.value++;
    }
  }

  /// Theme mode and app style, picked together.
  Future<void> _doPickAppearance(BuildContext context) async {
    final picked = await ProfileSheets.appearance(
      context,
      mode: theme.themeMode,
      style: theme.style,
    );
    if (picked == null) return;
    await theme.setThemeMode(picked.mode);
    await theme.setStyle(picked.style);
  }

  Future<void> _doNavigateToCategorySettings(BuildContext context) async {
    if (settings.value.birthYear == null) {
      await pickBirthYear(context);
      if (settings.value.birthYear == null) return;
    }
    if (!context.mounted) return;

    _onboarding.completeCategoriesTask();

    ProfileRoutes.categorySettings(context);
  }
}
