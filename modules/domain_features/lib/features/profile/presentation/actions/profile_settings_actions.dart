import 'package:cc_sdk/export_cc_sdk.dart' hide getIt;
import 'package:injectable/injectable.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:theme/export_theme.dart';

import '../../domain/entities/profile_settings_entity.dart';
import '../../domain/usecases/get_profile_settings_usecase.dart';
import '../../domain/usecases/update_profile_settings_usecase.dart';
import 'reminder_switch_effects.dart';

/// Reads and saves the profile settings, plus the side effects a settings
/// change needs outside the profile (notification permission, app theme).
@injectable
class ProfileSettingsActions {
  ProfileSettingsActions(
    this._getSettings,
    this._updateSettings,
    this._reminderEffects,
    this._themeProvider,
    this._deviceInfo,
  );

  final GetProfileSettingsUseCase _getSettings;
  final UpdateProfileSettingsUseCase _updateSettings;
  final ReminderSwitchEffects _reminderEffects;
  final ThemeProvider _themeProvider;
  final CcDeviceInfoService _deviceInfo;

  Future<ProfileSettingsEntity> load() => _getSettings();

  Future<void> save(ProfileSettingsEntity settings) =>
      _updateSettings(settings);

  /// True when the user allowed notifications (needed for reminders).
  Future<bool> requestReminderPermission() =>
      _reminderEffects.requestPermission();

  /// Schedules or cancels the reminders to match the saved switch value.
  Future<void> applyReminderSwitch() => _reminderEffects.applySaved();

  /// The app's single theme-mode owner; the Profile reads and changes the
  /// mode through it only (it is not part of [ProfileSettingsEntity]).
  ThemeProvider get theme => _themeProvider;

  Future<String> appVersion() => _deviceInfo.getAppVersion();

  static const String _signInReminderDismissedKey =
      'profile_sign_in_reminder_dismissed';

  /// Once dismissed, the sign-in reminder never comes back.
  Future<bool> hasSignInReminderDismissed() async =>
      (await SharedPreferences.getInstance()).getBool(
        _signInReminderDismissedKey,
      ) ??
      false;

  Future<void> dismissSignInReminder() async =>
      (await SharedPreferences.getInstance()).setBool(
        _signInReminderDismissedKey,
        true,
      );
}
