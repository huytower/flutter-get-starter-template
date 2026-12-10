import 'package:domain_features/core/contracts/financial_refresh_provider.dart';
import 'package:injectable/injectable.dart';
import 'package:internet_connection_checker_plus/internet_connection_checker_plus.dart';

import '../../features/profile/data/services/account_settings_sync.dart';
import 'remote_pull_service.dart';

/// The download side of the sync: adopt the account's settings, merge the
/// cloud state into Hive, and let the mounted screens drop what they loaded.
@lazySingleton
class CloudPullRunner {
  CloudPullRunner(
    this._remotePull,
    this._accountSettings,
    this._connection,
    this._refresh,
  );

  final RemotePullService _remotePull;
  final AccountSettingsSync _accountSettings;
  final InternetConnection _connection;
  final FinancialRefreshProvider _refresh;

  /// Settings come first: the book currency must match before records arrive.
  Future<void> adoptAccount() => _accountSettings.adoptAccount();

  /// Merges [userId]'s Firestore state into Hive and refreshes the UI; does
  /// nothing while offline.
  Future<void> pull(String userId) async {
    if (!await _connection.hasInternetAccess) return;
    await _remotePull.pullAndRefresh(userId);
  }

  /// Makes every mounted controller forget what it loaded.
  Future<void> releaseLoaded() => _refresh.releaseAllLoaded();
}
