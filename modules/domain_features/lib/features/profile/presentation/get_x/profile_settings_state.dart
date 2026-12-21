part of 'profile_controller.dart';

extension _ProfileSettingsState on ProfileController {
  Future<void> _syncStoredCurrency() async {
    final stored = await _settingsActions.load();
    if (stored.currencyCode == settings.value.currencyCode) return;
    settings.value = settings.value.copyWith(
      currencyCode: stored.currencyCode,
      currencySelectionSource: stored.currencySelectionSource,
      currencyDetectionCountryCode: stored.currencyDetectionCountryCode,
    );
  }

  Future<void> _loadSignInReminder() async {
    signInReminderDismissed.value = await _settingsActions
        .hasSignInReminderDismissed();
  }

  Future<void> _loadAiSharing() async {
    aiSharingEnabled.value = await _app.hasAiSharingEnabled();
  }

  /// Shows [updated] immediately, then persists it.
  Future<void> _save(ProfileSettingsEntity updated) async {
    settings.value = updated;
    await _settingsActions.save(updated);
  }

  Future<void> _reloadSettings() async {
    try {
      layoutStatus.value = CcLayoutStatus.loading;
      settings.value = await _settingsActions.load();
      appVersion.value = await _settingsActions.appVersion();
      unawaited(userLevel.refresh());
      layoutStatus.value = CcLayoutStatus.success;
    } catch (e) {
      Catcher2.reportCheckedError(e, StackTrace.current);
      layoutStatus.value = CcLayoutStatus.error;
    }
  }
}
