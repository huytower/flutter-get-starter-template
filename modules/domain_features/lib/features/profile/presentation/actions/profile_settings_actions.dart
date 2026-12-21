import 'package:injectable/injectable.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:theme/export_theme.dart';

import '../../domain/entities/profile_settings_entity.dart';
import '../../domain/usecases/get_profile_settings_usecase.dart';
import '../../domain/usecases/update_profile_settings_usecase.dart';
import '../get_x/currency_selection_controller.dart';
import 'profile_device_actions.dart';

/// Reads and saves the profile settings, plus the side effects a settings
/// change needs outside the profile (notification permission, app theme).
@injectable
class ProfileSettingsActions {
  ProfileSettingsActions(
    this._getSettings,
    this._updateSettings,
    this._device,
    this.currencySelection,
  );

  final GetProfileSettingsUseCase _getSettings;
  final UpdateProfileSettingsUseCase _updateSettings;
  final ProfileDeviceActions _device;
  final CurrencySelectionController currencySelection;

  Future<ProfileSettingsEntity> load() => _getSettings();

  Future<void> save(ProfileSettingsEntity settings) =>
      _updateSettings(settings);

  /// True when the user allowed notifications (needed for reminders).
  Future<bool> requestReminderPermission() =>
      _device.requestReminderPermission();

  /// The app's single theme-mode owner; the Profile reads and changes the
  /// mode through it only (it is not part of [ProfileSettingsEntity]).
  ThemeProvider get theme => _device.theme;

  Future<String> appVersion() => _device.appVersion();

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
