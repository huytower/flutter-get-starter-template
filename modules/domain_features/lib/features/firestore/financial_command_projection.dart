import 'dart:convert';

import 'package:app_config/data/datasources/local/box/app_storage/prj_app_storage.dart';
import 'package:app_config/data/datasources/local/box/prj_hive_box.dart';
import 'package:app_config/data/datasources/local/box/prj_hive_opener.dart';
import 'package:easy_localization/easy_localization.dart' as el;
import 'package:hive_ce/hive_ce.dart';
import 'package:injectable/injectable.dart';
import 'package:message/export_message.dart';

import '../budget_limit/data/models/budget_limit_model.dart';
import '../category/data/models/category_model.dart';
import '../liability/data/models/liability_model.dart';
import '../profile/data/models/account_settings_snapshot.dart';
import '../reconciliation/data/models/reconciliation_model.dart';
import '../transaction/data/models/transaction_model.dart';
import '../wallet/data/models/wallet_hive_model.dart';
import 'enum/sync_status.dart';
import 'pending_cloud_deletes.dart';

/// Applies server records while preserving edits made after a proposal was sent.
@lazySingleton
class FinancialCommandProjection {
  Future<void> apply(
    Map<String, dynamic> snapshot,
    Map<String, dynamic> proposal,
    bool Function() hasCurrentSession,
  ) async {
    await _applySettings(snapshot, proposal, hasCurrentSession);
    await _apply<WalletHiveModel>(
      'wallets',
      PrjHiveBox.WALLET_BOX_NAME,
      snapshot,
      proposal,
      WalletHiveModel.fromFirestoreData,
      (m) => m.toFirestoreData(),
      (m) => m.syncMetadata.status,
      hasCurrentSession,
    );
    await _apply<TransactionModel>(
      'transactions',
      PrjHiveBox.TRANSACTION_BOX_NAME,
      snapshot,
      proposal,
      TransactionModel.fromFirestoreData,
      (m) => m.toFirestoreData(),
      (m) => m.syncMetadata.status,
      hasCurrentSession,
    );
    await _apply<LiabilityModel>(
      'loans',
      PrjHiveBox.LIABILITY_BOX_NAME,
      snapshot,
      proposal,
      LiabilityModel.fromFirestoreData,
      (m) => m.toFirestoreData(),
      (m) => m.syncMetadata.status,
      hasCurrentSession,
    );
    await _apply<ReconciliationModel>(
      'reconciliations',
      PrjHiveBox.RECONCILIATION_BOX_NAME,
      snapshot,
      proposal,
      ReconciliationModel.fromFirestoreData,
      (m) => m.toFirestoreData(),
      (m) => m.syncMetadata.status,
      hasCurrentSession,
    );
    await _apply<BudgetLimitModel>(
      'budgets',
      PrjHiveBox.BUDGET_BOX_NAME,
      snapshot,
      proposal,
      BudgetLimitModel.fromFirestoreData,
      (m) => m.toFirestoreData(),
      (m) => m.syncMetadata.status,
      hasCurrentSession,
    );
    await _apply<CategoryModel>(
      'categories',
      PrjHiveBox.CATEGORY_BOX_NAME,
      snapshot,
      proposal,
      CategoryModel.fromFirestoreData,
      (m) => m.toFirestoreData(),
      (m) => m.syncMetadata.status,
      hasCurrentSession,
    );
  }

  Future<void> _applySettings(
    Map<String, dynamic> snapshot,
    Map<String, dynamic> proposal,
    bool Function() hasCurrentSession,
  ) async {
    if (!hasCurrentSession()) return;
    final storage = PrjAppStorage.instance;
    final state = Map<String, dynamic>.from(snapshot['state'] as Map);
    final profile = Map<String, dynamic>.from(snapshot['profile'] as Map);
    final settings = Map<String, dynamic>.from(
      profile['settings'] as Map? ?? {},
    );
    final remote = AccountSettingsSnapshot.fromJson({
      ...settings,
      'currencyCode': state['currencyCode'],
      'weeklyAuditDayIndex': state['auditDay'],
    });
    final local = AccountSettingsSnapshot.fromStorage(storage);
    final base = AccountSettingsSnapshot.decode(
      storage.accountSettingsSyncedJson,
    );
    final hasSubmitted =
        proposal.containsKey('profile/settings') &&
        _same(local.toJson(), proposal['profile/settings']);
    final merged = hasSubmitted
        ? remote
        : local.mergeWith(remote: remote, base: base);
    merged.applyTo(storage);
    storage.currencyCode = state['currencyCode'] as String;
    storage.hasPaidVip = settings['hasPaidVip'] as bool?;
    storage.accountSettingsSyncedJson = remote.encode();
    storage.pendingCloudDeletes = (storage.pendingCloudDeletes ?? []).where((
      key,
    ) {
      if (proposal.containsKey(key)) return false;
      final parts = key.split('/');
      if (parts.length != 2) return true;
      final record = (snapshot[parts[0]] as Map?)?[parts[1]] as Map?;
      return record != null && record['archivedAt'] == null;
    }).toList();
    await storage.save();
  }

  Future<void> _apply<T>(
    String name,
    String boxName,
    Map<String, dynamic> snapshot,
    Map<String, dynamic> proposal,
    T Function(Map<String, dynamic>, String) decode,
    Map<String, dynamic> Function(T) encode,
    SyncStatus Function(T) status,
    bool Function() hasCurrentSession,
  ) async {
    if (!hasCurrentSession()) return;
    final box = Hive.isBoxOpen(boxName)
        ? Hive.box<T>(boxName)
        : await PrjHiveOpener.openBox<T>(boxName);
    final remote = Map<String, dynamic>.from(snapshot[name] as Map);
    final keys = {...box.keys.map((key) => key.toString()), ...remote.keys};
    for (final id in keys) {
      if (!hasCurrentSession()) return;
      final key = '$name/$id';
      final local = box.get(id);
      final submitted = proposal[key];
      final hasSubmitted = proposal.containsKey(key);
      if (local != null &&
          status(local) != SyncStatus.synced &&
          (!hasSubmitted || !_same(encode(local), submitted)))
        continue;
      if (local == null && PendingCloudDeletes.has(name, id) && !hasSubmitted) {
        continue;
      }
      final data = remote[id] == null
          ? null
          : Map<String, dynamic>.from(remote[id] as Map);
      if (data == null || data['archivedAt'] != null) {
        if (local != null) await box.delete(id);
      } else {
        if (name == 'transactions' && data['reconciliationId'] != null) {
          data['category'] = el.tr(
            PrjLocaleKeys.reconciliation_adjustment_category,
          );
          data['note'] = el.tr(
            data['type'] == 'income'
                ? PrjLocaleKeys.reconciliation_adjustment_surplus
                : PrjLocaleKeys.reconciliation_adjustment_shortfall,
          );
        }
        await box.put(id, decode(data, id));
      }
    }
    await box.flush();
  }

  static bool _same(Object? first, Object? second) =>
      jsonEncode(_stable(first)) == jsonEncode(_stable(second));

  static Object? _stable(Object? value) {
    if (value is Map) {
      final keys =
          value.keys.cast<String>().where((key) => key != 'updatedAt').toList()
            ..sort();
      return {for (final key in keys) key: _stable(value[key])};
    }
    if (value is List) return value.map(_stable).toList();
    return value;
  }
}
