import 'package:domain_features/features/firestore/enum/sync_status.dart';
import 'package:domain_features/features/firestore/models/sync_metadata.dart';
import 'transaction_model.dart';

/// Sync bookkeeping and the Firestore document form of a [TransactionModel].
extension TransactionModelSync on TransactionModel {
  SyncMetadata get syncMetadata => SyncMetadata(
    localId: id ?? '',
    remoteId: remoteId,
    status: syncStatus != null
        ? SyncStatus.values.firstWhere(
            (e) => e.name == syncStatus,
            orElse: () => SyncStatus.pending,
          )
        : SyncStatus.pending,
    lastSyncedAt: lastSyncedAt,
    lastModifiedAt: lastModifiedAt,
  );

  TransactionModel copyWithSyncMetadata(SyncMetadata metadata) {
    return TransactionModel(
      id: id,
      type: type,
      amount: amount,
      category: category,
      budgetId: budgetId,
      note: note,
      date: date,
      walletId: walletId,
      categoryId: categoryId,
      categoryIconCode: categoryIconCode,
      categoryIconFamily: categoryIconFamily,
      transferId: transferId,
      liabilityId: liabilityId,
      investmentWalletId: investmentWalletId,
      deletedAt: deletedAt,
      lat: lat,
      lng: lng,
      currencyCode: currencyCode,
      remoteId: metadata.remoteId,
      syncStatus: metadata.status.name,
      lastSyncedAt: metadata.lastSyncedAt,
      lastModifiedAt: metadata.lastModifiedAt,
    );
  }

  Map<String, dynamic> toFirestoreData() {
    return {
      'type': type,
      'amount': amount,
      'category': category,
      'categoryId': categoryId,
      'budgetId': budgetId,
      'note': note,
      'date': date,
      'walletId': walletId,
      'categoryIconCode': categoryIconCode,
      'categoryIconFamily': categoryIconFamily,
      'transferId': transferId,
      'liabilityId': liabilityId,
      'investmentWalletId': investmentWalletId,
      'deletedAt': deletedAt,
      'lat': lat,
      'lng': lng,
      'currencyCode': currencyCode ?? 'VND',
    };
  }
}
