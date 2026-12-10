import '../../features/budget_limit/data/models/budget_limit_model.dart';
import '../../features/category/data/models/category_model.dart';
import '../../features/liability/data/models/liability_model.dart';
import '../../features/reconciliation/data/models/reconciliation_model.dart';
import '../../features/transaction/data/models/transaction_model.dart';
import '../../features/wallet/data/models/wallet_hive_model.dart';
import 'enum/sync_status.dart';
import 'models/sync_metadata.dart';

/// Reads and rewrites the sync fields shared by the six financial Hive models,
/// which have no common base class.
class FinancialSyncModels {
  const FinancialSyncModels._();

  static String? localId<T>(T model) {
    if (model is WalletHiveModel) return model.id;
    if (model is TransactionModel) return model.id;
    if (model is BudgetLimitModel) return model.id;
    if (model is ReconciliationModel) return model.id;
    if (model is CategoryModel) return model.id;
    if (model is LiabilityModel) return model.id;
    return null;
  }

  static SyncStatus? syncStatusOf<T>(T model) {
    if (model is WalletHiveModel) return model.syncMetadata.status;
    if (model is TransactionModel) return model.syncMetadata.status;
    if (model is BudgetLimitModel) return model.syncMetadata.status;
    if (model is ReconciliationModel) return model.syncMetadata.status;
    if (model is CategoryModel) return model.syncMetadata.status;
    if (model is LiabilityModel) return model.syncMetadata.status;
    return null;
  }

  static DateTime? lastModifiedAt<T>(T model) {
    if (model is WalletHiveModel) return model.lastModifiedAt;
    if (model is TransactionModel) return model.lastModifiedAt;
    if (model is BudgetLimitModel) return model.lastModifiedAt;
    if (model is ReconciliationModel) return model.lastModifiedAt;
    if (model is CategoryModel) return model.lastModifiedAt;
    if (model is LiabilityModel) return model.lastModifiedAt;
    return null;
  }

  /// Returns [model] with its sync status replaced: `failed` for an upload
  /// that threw, `pending` for a record changed while it was uploading.
  ///
  /// No `errorMessage` is persisted (the Hive models have no field for it);
  /// the error is logged instead.
  static T withSyncStatus<T>(T model, SyncStatus status) =>
      _rewrite(model, (metadata) => metadata.copyWith(status: status));

  /// Returns [model] marked as uploaded to [remoteId].
  static T markSynced<T>(T model, String remoteId) => _rewrite(
    model,
    (metadata) => metadata.copyWith(
      remoteId: remoteId,
      status: SyncStatus.synced,
      lastSyncedAt: DateTime.now(),
    ),
  );

  static T _rewrite<T>(T model, SyncMetadata Function(SyncMetadata) change) {
    if (model is WalletHiveModel) {
      return model.copyWithSyncMetadata(change(model.syncMetadata)) as T;
    }
    if (model is TransactionModel) {
      return model.copyWithSyncMetadata(change(model.syncMetadata)) as T;
    }
    if (model is BudgetLimitModel) {
      return model.copyWithSyncMetadata(change(model.syncMetadata)) as T;
    }
    if (model is ReconciliationModel) {
      return model.copyWithSyncMetadata(change(model.syncMetadata)) as T;
    }
    if (model is CategoryModel) {
      return model.copyWithSyncMetadata(change(model.syncMetadata)) as T;
    }
    if (model is LiabilityModel) {
      return model.copyWithSyncMetadata(change(model.syncMetadata)) as T;
    }
    return model;
  }
}
