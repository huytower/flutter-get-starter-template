import 'package:cc_sdk/export_cc_sdk.dart';
import 'package:injectable/injectable.dart';
import 'package:theme/export_theme.dart';

import '../../../notification/notification_service.dart';

@injectable
class ProfileDeviceActions {
  ProfileDeviceActions(this._notifications, this.theme, this._device);

  final NotificationService _notifications;
  final ThemeProvider theme;
  final CcDeviceInfoService _device;

  Future<bool> requestReminderPermission() =>
      _notifications.requestPermission();
  Future<String> appVersion() => _device.getAppVersion();
}
