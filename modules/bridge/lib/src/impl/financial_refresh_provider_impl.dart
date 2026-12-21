import 'package:cc_sdk/export_cc_sdk.dart' hide getIt;
import 'package:domain_features/export_domain_features.dart';
import 'package:get/get.dart';
import 'package:injectable/injectable.dart';

/// The one place that knows which screen controllers hold financial state.
///
/// Each refresh runs only when that controller is mounted (`Get.isRegistered`),
/// so a feature can ask for a refresh without caring which screens are open.
@LazySingleton(as: FinancialRefreshProvider)
class FinancialRefreshProviderImpl implements FinancialRefreshProvider {
  FinancialRefreshProviderImpl(this._adviceCache);
  final AiAdviceCacheDataSource _adviceCache;
  @override
  Future<void> refreshWallets({bool showLoading = true}) async {
    if (Get.isRegistered<WalletController>()) {
      await Get.find<WalletController>().loadWallets(showLoading: showLoading);
    }
  }

  @override
  Future<void> refreshTransactions() async {
    if (Get.isRegistered<TransactionController>()) {
      await Get.find<TransactionController>().refreshData();
    }
  }

  @override
  void addWalletToTransactions(WalletEntity wallet) {
    if (Get.isRegistered<TransactionController>()) {
      Get.find<TransactionController>().wallets.add(wallet);
    }
  }

  @override
  void updateWalletInTransactions(WalletEntity wallet) {
    if (!Get.isRegistered<TransactionController>()) return;
    final transaction = Get.find<TransactionController>();
    final index = transaction.wallets.indexWhere((e) => e.id == wallet.id);
    if (index != -1) {
      transaction.wallets[index] = wallet;
    } else {
      transaction.loadWallets();
    }
  }

  @override
  void removeWalletFromTransactions(String walletId) {
    if (Get.isRegistered<TransactionController>()) {
      Get.find<TransactionController>().wallets.removeWhere(
        (e) => e.id == walletId,
      );
    }
  }

  @override
  Future<void> refreshBudgetAllocation({bool showLoading = true}) async {
    if (Get.isRegistered<BudgetAllocationController>()) {
      await Get.find<BudgetAllocationController>().loadAll(
        showLoading: showLoading,
      );
    }
  }

  @override
  Future<void> refreshBudgetLimits() async {
    if (Get.isRegistered<BudgetLimitController>()) {
      await Get.find<BudgetLimitController>().loadBudgets();
    }
  }

  @override
  Future<void> refreshBorrowForm() async {
    if (Get.isRegistered<BorrowFormController>()) {
      await Get.find<BorrowFormController>().loadLiabilities();
    }
  }

  @override
  Future<void> refreshLiabilityList() async {
    if (Get.isRegistered<LiabilityListController>()) {
      await Get.find<LiabilityListController>().load();
    }
  }

  @override
  Future<void> refreshReport({bool showLoading = true}) async {
    if (Get.isRegistered<ReportController>()) {
      await Get.find<ReportController>().load(showLoading: showLoading);
    }
  }

  @override
  Future<void> refreshReconciliationBalances() async {
    if (Get.isRegistered<ReconciliationController>()) {
      await Get.find<ReconciliationController>().loadBalances();
    }
  }

  @override
  Future<void> refreshCategorySettings() async {
    if (Get.isRegistered<CategorySettingsController>()) {
      await Get.find<CategorySettingsController>().load();
    }
  }

  /// [TransactionController.loadWallets] is a different controller with its
  /// own `RxList` and no loading flag, so it is always refreshed alongside
  /// [TransactionController.refreshWalletTotal].
  ///
  /// Every screen holding financial state is reloaded, each on its own: one
  /// failing reload must not leave the others showing the previous account.
  @override
  Future<void> refreshAllLoaded() async {
    await _step('reload wallets', () async {
      if (!Get.isRegistered<WalletController>()) return;
      final walletController = Get.find<WalletController>()..markDirty();
      await walletController.loadWallets(
        showLoading: false,
        forceRefresh: true,
      );
    });
    await _step('reload transactions', () async {
      if (!Get.isRegistered<TransactionController>()) return;
      final transaction = Get.find<TransactionController>();
      await Future.wait([
        transaction.refreshWalletTotal(),
        transaction.loadWallets(),
      ]);
    });
    await _step(
      'reload budget allocation',
      () => refreshBudgetAllocation(showLoading: false),
    );
    await _step('reload budget limits', refreshBudgetLimits);
    await _step('reload lend form', () async {
      if (Get.isRegistered<LendFormController>()) {
        await Get.find<LendFormController>().loadLiabilities();
      }
    });
    await _step('reload borrow form', refreshBorrowForm);
    await _step('reload liability list', refreshLiabilityList);
    await _step('reload report', () => refreshReport(showLoading: false));
    await _step('reload reconciliation', refreshReconciliationBalances);
    await _step('reload category settings', refreshCategorySettings);
  }

  /// The GetX controllers are `@lazySingleton` and never disposed, so without
  /// this the previous user's records stay live in their `Rx` fields.
  @override
  Future<void> releaseAllLoaded() async {
    if (Get.isRegistered<ReportController>())
      Get.find<ReportController>().clearForAccount();
    if (Get.isRegistered<TransactionController>()) {
      Get.find<TransactionController>()
        ..wallets.clear()
        ..walletTotal.value = 0;
    }
    if (Get.isRegistered<ReconciliationController>()) {
      Get.find<ReconciliationController>()
        ..balances.clear()
        ..history.clear();
    }
    if (Get.isRegistered<ExpenseFormController>())
      Get.find<ExpenseFormController>().clearForAccount();
    if (Get.isRegistered<IncomeFormController>())
      Get.find<IncomeFormController>().clearForAccount();
    if (Get.isRegistered<InvestmentFormController>())
      Get.find<InvestmentFormController>().clearForAccount();
    if (Get.isRegistered<BorrowFormController>())
      Get.find<BorrowFormController>().clearForAccount();
    if (Get.isRegistered<LendFormController>())
      Get.find<LendFormController>().clearForAccount();
    await _adviceCache.clearCache();
    await _step('release wallets', () async {
      if (Get.isRegistered<WalletController>()) {
        Get.find<WalletController>().wallets.clear();
      }
    });
    await _step('release budget allocation', () async {
      if (!Get.isRegistered<BudgetAllocationController>()) return;
      // The totals behind the investment / debt banners, not only the list.
      Get.find<BudgetAllocationController>()
        ..liabilityBalances.clear()
        ..liabilityBalance.value = 0
        ..borrowBalance.value = 0
        ..lendBalance.value = 0
        ..insights.value = null;
    });
    await _step('release budget limits', () async {
      if (Get.isRegistered<BudgetLimitController>()) {
        Get.find<BudgetLimitController>().budgets.clear();
      }
    });
    await _step('release lend / borrow forms', () async {
      if (Get.isRegistered<LendFormController>()) {
        Get.find<LendFormController>().clearFormOnLogout();
      }
      if (Get.isRegistered<BorrowFormController>()) {
        Get.find<BorrowFormController>().clearFormOnLogout();
      }
    });
    await _step('release liability list', () async {
      if (Get.isRegistered<LiabilityListController>()) {
        Get.find<LiabilityListController>().liabilities.clear();
      }
    });
  }

  Future<void> _step(String name, Future<void> Function() run) async {
    try {
      await run();
      '[LocalReset] $name ok'.Log('FinancialRefreshProvider');
    } catch (e) {
      '[LocalReset] $name FAILED: $e'.Log('FinancialRefreshProvider');
    }
  }

  /// The profile screen keeps a full copy of the settings in memory and saves
  /// it back whole, so it must re-read them before its next save; otherwise
  /// the previous account's values would overwrite the new account's.
  @override
  Future<void> reloadAccountSettings() async {
    if (Get.isRegistered<GuidelineController>()) {
      await Get.find<GuidelineController>().reloadForAccount();
    }
    if (Get.isRegistered<ProfileController>()) {
      await Get.find<ProfileController>().reloadSettings();
    }
    // Resolved here, not injected: the level use case reads the profile
    // repository, which depends on the sync service that depends on this.
    await getIt<UserLevelController>().refresh();
  }
}
