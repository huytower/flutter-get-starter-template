import 'package:app_config/data/datasources/local/box/prj_hive_box.dart';
import 'package:cc_sdk/export_cc_sdk.dart' hide getIt;
import 'package:domain_features/core/data/sync/firestore_sync_service.dart';
import 'package:hive_ce/hive_ce.dart';
import 'package:injectable/injectable.dart';

import '../../features/budget_limit/data/models/budget_limit_model.dart';
import '../../features/category/data/models/category_model.dart';
import '../../features/liability/data/models/liability_model.dart';
import '../../features/reconciliation/data/models/reconciliation_model.dart';
import '../../features/transaction/data/models/transaction_model.dart';
import '../../features/wallet/data/models/wallet_hive_model.dart';

/// Empties the six financial Hive boxes (and the pull cursors that go with
/// them) when the account changes or the user signs out.
@lazySingleton
class FinancialBoxWiper {
  FinancialBoxWiper(this._syncService);

  final FirestoreSyncService _syncService;

  static const String _tag = 'FinancialDataSyncService';

  Future<void> wipe() async {
    _assertAllFinancialBoxesWired();
    await _wipeBox<WalletHiveModel>(PrjHiveBox.WALLET_BOX_NAME);
    await _wipeBox<CategoryModel>(PrjHiveBox.CATEGORY_BOX_NAME);
    await _wipeBox<TransactionModel>(PrjHiveBox.TRANSACTION_BOX_NAME);
    await _wipeBox<BudgetLimitModel>(PrjHiveBox.BUDGET_BOX_NAME);
    await _wipeBox<ReconciliationModel>(PrjHiveBox.RECONCILIATION_BOX_NAME);
    await _wipeBox<LiabilityModel>(PrjHiveBox.LIABILITY_BOX_NAME);
    // Empty boxes need a full pull, not "only what changed since".
    await _syncService.resetPullCursors();
  }

  /// Box names wired into [wipe].
  ///
  /// `hive_ce` matches a box's registered model by **exact** `Type`
  /// equality, so those two methods cannot iterate [PrjHiveBox.financialBoxes]
  /// generically — the type argument has to be supplied per box. This set is
  /// what makes that wiring auditable: if a seventh financial box is added, the
  /// guard below reports it instead of silently leaving it behind.
  static const Set<String> _typedFinancialBoxes = {
    PrjHiveBox.WALLET_BOX_NAME,
    PrjHiveBox.CATEGORY_BOX_NAME,
    PrjHiveBox.TRANSACTION_BOX_NAME,
    PrjHiveBox.BUDGET_BOX_NAME,
    PrjHiveBox.RECONCILIATION_BOX_NAME,
    PrjHiveBox.LIABILITY_BOX_NAME,
  };

  /// Fails loudly when a financial box has no typed accessor, rather than
  /// letting it be skipped in silence on every logout.
  static void _assertAllFinancialBoxesWired() {
    final unwired = PrjHiveBox.financialBoxes
        .where((name) => !_typedFinancialBoxes.contains(name))
        .toList(growable: false);
    if (unwired.isEmpty) return;
    '⚠️ financial box(es) with no typed accessor — they will never be '
            'cleared on logout: $unwired'
        .Log(_tag);
  }

  /// Clears one financial box using the model type it was registered with.
  ///
  /// `Hive.box(name)` infers `dynamic`, and `hive_ce` compares `valueType` by
  /// exact equality rather than subtyping, so it throws `HiveError: The box
  /// "wallet" is already open and of type Box<WalletHiveModel>` for every
  /// typed box. The failure is caught per box on purpose: a single throw used
  /// to abort the remaining boxes and the caller still reported success.
  Future<void> _wipeBox<T>(String boxName) async {
    try {
      if (Hive.isBoxOpen(boxName)) {
        final cleared = await Hive.box<T>(boxName).clear();
        '[CacheWipe] $boxName: $cleared records'.Log(_tag);
      } else {
        await Hive.deleteBoxFromDisk(boxName);
      }
    } on HiveError catch (e) {
      'Cache wipe skipped $boxName: $e'.Log(_tag);
    }
  }
}
