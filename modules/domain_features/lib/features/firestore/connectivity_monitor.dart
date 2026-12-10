import 'dart:async';

import 'package:cc_sdk/export_cc_sdk.dart' hide getIt;
import 'package:get/get.dart';
import 'package:injectable/injectable.dart';
import 'package:internet_connection_checker_plus/internet_connection_checker_plus.dart';

/// Whether the device is online, kept live for the sync-status indicator.
///
/// [hasOnline] starts pessimistic (`false`) and is corrected by [probe] before
/// anything destructive (logout / cache clear) consults it: `onStatusChange`
/// does not emit an initial value, so a device that boots offline would
/// otherwise report "online" until connectivity actually changed.
@lazySingleton
class ConnectivityMonitor {
  ConnectivityMonitor(this._connection);

  final InternetConnection _connection;

  final RxBool hasOnline = false.obs;

  // ignore: cancel_subscriptions
  StreamSubscription<InternetStatus>? _subscription;

  /// Calls [onChange] on every connectivity change; safe to call twice.
  void watch(void Function(bool online) onChange) {
    _subscription ??= _connection.onStatusChange.listen((status) {
      final online = status == InternetStatus.connected;
      hasOnline.value = online;
      onChange(online);
    });
  }

  /// Asks the connectivity checker for the real current state and mirrors it
  /// into [hasOnline]. Fails closed — if the probe itself throws we treat the
  /// device as offline, because every destructive path keys off this value.
  Future<bool> probe() async {
    try {
      final online = await _connection.hasInternetAccess;
      hasOnline.value = online;
      return online;
    } catch (e) {
      hasOnline.value = false;
      '[LOGOUT_DEBUG] Connectivity probe failed, treating as offline: $e'.Log(
        'FinancialDataSyncService',
      );
      return false;
    }
  }
}
