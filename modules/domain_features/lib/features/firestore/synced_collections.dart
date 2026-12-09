import '../profile/data/datasources/account_settings_sync_datasource.dart';

/// Every Firestore collection the app keeps under `users/{uid}/`. Deleting an
/// account erases all of them, so a new synced collection must be added here.
abstract final class SyncedCollections {
  static const List<String> all = [
    'wallets',
    'transactions',
    'budgets',
    'reconciliations',
    'categories',
    'loans',
    'deletions',
    AccountSettingsSyncDataSource.collectionName,
  ];
}
