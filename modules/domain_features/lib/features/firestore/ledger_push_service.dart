import 'package:app_config/data/datasources/local/box/prj_hive_box.dart';
import 'package:injectable/injectable.dart';

import '../../features/reconciliation/data/datasources/reconciliation_sync_datasource.dart';
import '../../features/reconciliation/data/models/reconciliation_model.dart';
import '../../features/transaction/data/datasources/transaction_sync_datasource.dart';
import '../../features/transaction/data/models/transaction_model.dart';
import '../../features/wallet/data/datasources/wallet_sync_datasource.dart';
import '../../features/wallet/data/models/wallet_hive_model.dart';
import 'pending_record_pusher.dart';

/// Pushes the records that hold the user's money: wallets, transactions and
/// reconciliations.
@lazySingleton
class LedgerPushService {
  LedgerPushService(
    this._pusher,
    this._walletSync,
    this._transactionSync,
    this._reconciliationSync,
  );

  final PendingRecordPusher _pusher;
  final WalletSyncDataSource _walletSync;
  final TransactionSyncDataSource _transactionSync;
  final ReconciliationSyncDataSource _reconciliationSync;

  Future<void> pushPending() async {
    await _pusher.pushBox<WalletHiveModel>(
      boxName: PrjHiveBox.WALLET_BOX_NAME,
      syncFn: _walletSync.syncWallet,
    );
    await _pusher.pushBox<TransactionModel>(
      boxName: PrjHiveBox.TRANSACTION_BOX_NAME,
      syncFn: _transactionSync.syncTransaction,
    );
    await _pusher.pushBox<ReconciliationModel>(
      boxName: PrjHiveBox.RECONCILIATION_BOX_NAME,
      syncFn: _reconciliationSync.syncReconciliation,
    );
  }
}
