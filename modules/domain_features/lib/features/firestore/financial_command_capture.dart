import 'package:app_config/data/datasources/local/box/app_storage/prj_app_storage.dart';
import 'package:app_config/data/datasources/local/box/prj_hive_box.dart';
import 'package:hive_ce/hive_ce.dart';
import 'package:injectable/injectable.dart';

import '../budget_limit/data/models/budget_limit_model.dart';
import '../category/data/models/category_model.dart';
import '../liability/data/models/liability_model.dart';
import '../profile/data/models/account_settings_snapshot.dart';
import '../reconciliation/data/models/reconciliation_model.dart';
import '../transaction/data/models/transaction_model.dart';
import '../wallet/data/models/wallet_hive_model.dart';
import 'captured_financial_command.dart';
import 'enum/sync_status.dart';
import 'financial_command_cache.dart';

part 'financial_command_capture_records.dart';

/// Captures one business operation, including both transaction legs.
@lazySingleton
class FinancialCommandCapture {
  FinancialCommandCapture(this._cache);
  final FinancialCommandCache _cache;

  bool get hasPendingRecords =>
      (PrjAppStorage.instance.pendingCloudDeletes?.isNotEmpty ?? false) ||
      (_box<WalletHiveModel>(
            PrjHiveBox.WALLET_BOX_NAME,
          )?.values.any((m) => m.syncMetadata.status != SyncStatus.synced) ??
          false) ||
      (_box<TransactionModel>(
            PrjHiveBox.TRANSACTION_BOX_NAME,
          )?.values.any((m) => m.syncMetadata.status != SyncStatus.synced) ??
          false) ||
      (_box<ReconciliationModel>(
            PrjHiveBox.RECONCILIATION_BOX_NAME,
          )?.values.any((m) => m.syncMetadata.status != SyncStatus.synced) ??
          false) ||
      (_box<LiabilityModel>(
            PrjHiveBox.LIABILITY_BOX_NAME,
          )?.values.any((m) => m.syncMetadata.status != SyncStatus.synced) ??
          false) ||
      (_box<BudgetLimitModel>(
            PrjHiveBox.BUDGET_BOX_NAME,
          )?.values.any((m) => m.syncMetadata.status != SyncStatus.synced) ??
          false) ||
      (_box<CategoryModel>(
            PrjHiveBox.CATEGORY_BOX_NAME,
          )?.values.any((m) => m.syncMetadata.status != SyncStatus.synced) ??
          false);

  CapturedFinancialCommand? next(String ownerId) {
    final storage = PrjAppStorage.instance;
    if (storage.financialDataOwnerId != ownerId)
      throw StateError('Owner changed');
    final confirmed = _cache.confirmed(ownerId);
    if (confirmed == null) return null;
    final deleted = storage.pendingCloudDeletes ?? [];
    for (final key in deleted) {
      final parts = key.split('/');
      if (parts.length != 2) throw StateError('Malformed pending deletion');
      final name = parts[0], id = parts[1];
      final record = (confirmed[name] as Map?)?[id];
      if (record == null) continue;
      final kind = switch (name) {
        'reconciliations' => 'undo',
        'wallets' => 'deleteWallet',
        'loans' => 'deleteLoan',
        'budgets' => 'deleteBudget',
        'categories' => 'deleteCategory',
        _ => throw StateError('Unsupported pending deletion'),
      };
      final proposal = <String, dynamic>{key: null};
      if (name == 'reconciliations') {
        final ids = (record as Map)['adjustmentTransactionIds'] as List;
        final box = _box<TransactionModel>(PrjHiveBox.TRANSACTION_BOX_NAME);
        for (final id in ids) {
          proposal['transactions/$id'] = box?.get(id)?.toFirestoreData();
        }
      } else if (name == 'wallets' || name == 'loans') {
        final box = _box<TransactionModel>(PrjHiveBox.TRANSACTION_BOX_NAME);
        for (final transaction in box?.values ?? <TransactionModel>[]) {
          if (transaction.walletId == id ||
              transaction.investmentWalletId == id ||
              transaction.liabilityId == id) {
            proposal['transactions/${transaction.id}'] = transaction
                .toFirestoreData();
          }
        }
      }
      return CapturedFinancialCommand({'kind': kind, 'id': id}, proposal);
    }
    final wallet = _capture<WalletHiveModel>(
      'wallets',
      PrjHiveBox.WALLET_BOX_NAME,
      'saveWallet',
      (m) => m.id,
      (m) => m.toFirestoreData()..remove('updatedAt'),
      (m) => m.toFirestoreData(),
      (m) => m.syncMetadata.status,
    );
    if (wallet != null) return wallet;
    final loan = _capture<LiabilityModel>(
      'loans',
      PrjHiveBox.LIABILITY_BOX_NAME,
      'saveLoan',
      (m) => m.id,
      (m) => m.toFirestoreData(),
      (m) => m.toFirestoreData(),
      (m) => m.syncMetadata.status,
    );
    if (loan != null) {
      final record = loan.operation['record'] as Map;
      if ((confirmed['loans'] as Map)[record['id']] == null) {
        final transaction =
            _box<TransactionModel>(PrjHiveBox.TRANSACTION_BOX_NAME)?.values
                .where(
                  (model) =>
                      model.liabilityId == record['id'] &&
                      model.deletedAt == null &&
                      ['debt_borrow', 'debt_lend'].contains(model.type) &&
                      model.syncMetadata.status != SyncStatus.synced,
                )
                .firstOrNull;
        if (transaction == null)
          throw StateError('Initial loan transaction required');
        return CapturedFinancialCommand(
          {
            ...loan.operation,
            'initialTransaction': _dates({
              'id': transaction.id,
              ...transaction.toFirestoreData()..remove('deletedAt'),
            }),
          },
          {
            ...loan.proposal,
            'transactions/${transaction.id}': transaction.toFirestoreData(),
          },
        );
      }
      return loan;
    }
    final transaction = _transactions();
    if (transaction != null) return transaction;
    final budget = _capture<BudgetLimitModel>(
      'budgets',
      PrjHiveBox.BUDGET_BOX_NAME,
      'saveBudget',
      (m) => m.id,
      (m) => m.toFirestoreData(),
      (m) => m.toFirestoreData(),
      (m) => m.syncMetadata.status,
    );
    if (budget != null) return budget;
    final category = _capture<CategoryModel>(
      'categories',
      PrjHiveBox.CATEGORY_BOX_NAME,
      'saveCategory',
      (m) => m.id,
      (m) => m.toFirestoreData(),
      (m) => m.toFirestoreData(),
      (m) => m.syncMetadata.status,
    );
    if (category != null) return category;
    final reconciliations = _box<ReconciliationModel>(
      PrjHiveBox.RECONCILIATION_BOX_NAME,
    );
    for (final record in reconciliations?.values ?? <ReconciliationModel>[]) {
      if (record.syncMetadata.status == SyncStatus.synced) continue;
      final proposal = <String, dynamic>{
        'reconciliations/${record.id}': record.toFirestoreData(),
      };
      final transactions = _box<TransactionModel>(
        PrjHiveBox.TRANSACTION_BOX_NAME,
      );
      for (final id in record.adjustmentTransactionIds) {
        proposal['transactions/$id'] = transactions?.get(id)?.toFirestoreData();
      }
      return CapturedFinancialCommand(
        {
          'kind': 'reconcile',
          'actualByWalletId':
              record.countedActualByWalletId ??
              (throw StateError(
                'Pending reconciliation requires migration review',
              )),
        },
        proposal,
        operationId: record.id,
      );
    }
    final state = Map<String, dynamic>.from(confirmed['state'] as Map);
    if (storage.weeklyAuditDayIndex != null &&
        storage.weeklyAuditDayIndex != state['auditDay']) {
      return CapturedFinancialCommand(
        {'kind': 'setAuditDay', 'auditDay': storage.weeklyAuditDayIndex},
        {
          'profile/settings': AccountSettingsSnapshot.fromStorage(
            storage,
          ).toJson(),
        },
      );
    }
    final local = AccountSettingsSnapshot.fromStorage(storage);
    final base = AccountSettingsSnapshot.decode(
      storage.accountSettingsSyncedJson,
    );
    if (!local.sameAs(base)) {
      final values = Map<String, dynamic>.from(local.toJson())
        ..remove('currencyCode')
        ..remove('weeklyAuditDayIndex')
        ..remove('weeklyAuditDayChangedAt');
      return CapturedFinancialCommand(
        {'kind': 'saveSettings', 'record': _dates(values)},
        {'profile/settings': local.toJson()},
      );
    }
    return null;
  }

  Box<T>? _box<T>(String name) =>
      Hive.isBoxOpen(name) ? Hive.box<T>(name) : null;

  static Map<String, dynamic> _dates(Map<String, dynamic> data) => {
    for (final entry in data.entries)
      entry.key:
          entry.value is String &&
              [
                'date',
                'createdAt',
                'updatedAt',
                'dueDate',
                'finalDueDate',
                'levelFeatureAnchorAt',
              ].contains(entry.key)
          ? DateTime.parse(entry.value as String).toUtc().toIso8601String()
          : entry.value is List
          ? (entry.value as List)
                .map(
                  (item) => item is Map
                      ? _dates(Map<String, dynamic>.from(item))
                      : item,
                )
                .toList()
          : entry.value,
  };
}
