import 'package:cc_sdk/export_cc_sdk.dart' hide getIt;
import 'package:cc_sdk_ui/export_cc_sdk_ui.dart';
import 'package:domain_features/core/constant/currency_constants.dart';
import 'package:domain_features/core/domain/entities/wallet_entity.dart';
import 'package:domain_features/core/exchange_rates/currency_conversion_service.dart';
import 'package:domain_features/core/get_x/prj_get_controller.dart';
import 'package:domain_features/features/wallet/domain/services/wallet_deletion_rule.dart';
import 'package:domain_features/features/wallet/domain/services/wallet_ledger.dart';
import 'package:domain_features/features/wallet/domain/services/wallet_mutations.dart';
import 'package:domain_features/features/wallet/domain/usecases/load_wallet_overview_usecase.dart';
import 'package:get/get.dart';
import 'package:injectable/injectable.dart';

import '../helper/wallet_ordering.dart';
import 'coalesced_load.dart';
import 'wallet_change_effects.dart';
import 'wallet_totals_refresh.dart';

export 'package:domain_features/features/wallet/domain/entities/wallet_delete_outcome.dart';
export 'wallet_edits.dart';

/// State of the wallet screens: the wallet list, each wallet's book and
/// display balance, investment stats and the header totals.
///
/// Data work is delegated: [LoadWalletOverviewUseCase] loads, [WalletLedger]
/// derives balances, [EmergencyFundAccess] gates the emergency fund, and
/// [WalletChangeEffects] tells other features about changes. The bottom
/// sheets are opened through the `WalletSheets` extension.
@lazySingleton
class WalletController extends PrjGetController {
  WalletController(
    this._loadOverview,
    this._ledger,
    this.mutations,
    this.effects,
  );

  final LoadWalletOverviewUseCase _loadOverview;
  final WalletLedger _ledger;

  /// The wallet writes (used by the wallet edits).
  final WalletMutations mutations;

  /// Cross-feature effects of wallet changes (also used by the sheets).
  final WalletChangeEffects effects;

  /// Kept for screens that still convert through this controller; new code
  /// injects [CurrencyConversionService] directly.
  CurrencyConversionService get conversionService => _ledger.conversionService;

  final RxInt currentNavIndex = 1.obs;
  final RxBool hasBalanceVisible = true.obs;

  /// When true, the wallet list shows edit/delete affordances on each item.
  final RxBool hasEditMode = false.obs;

  final RxBool hasVip = false.obs;
  final RxString currencyCode = CurrencyConstants.defaultCurrencyCode.obs;
  final RxMap<String, int> displayBalances = <String, int>{}.obs;

  final RxList<WalletEntity> wallets = <WalletEntity>[].obs;
  final RxInt totalBalance = 0.obs;
  final RxInt liquidBalance = 0.obs;
  final RxInt investmentBalance = 0.obs;
  final RxInt emergencyFundBalance = 0.obs;
  final RxInt liabilityBalance = 0.obs;

  /// Monthly investment totals (current month).
  final RxInt monthlyInvested = 0.obs;
  final RxInt monthlyReturned = 0.obs;

  /// Monthly ROI: (Monthly Return - Monthly Contributed) / Monthly Contributed.
  final RxDouble monthlyRoiPercent = 0.0.obs;

  /// Monthly Breakeven: Monthly Return / Monthly Contributed.
  final RxDouble monthlyBreakevenPercent = 0.0.obs;

  /// All-time investment totals.
  final RxInt allTimeInvested = 0.obs;
  final RxInt allTimeReturned = 0.obs;

  /// Σ (Thu vào - Chi ra) ÷ Σ Chi ra across every investment position.
  final RxDouble investmentRoiPercent = 0.0.obs;

  /// Σ Thu vào ÷ Σ Chi ra across every investment position (Recovery rate).
  final RxDouble investmentBreakevenPercent = 0.0.obs;

  /// Ids of wallets that have at least one (non-deleted) transaction. Used to
  /// lock the opening balance once a wallet has activity.
  final Set<String> _walletsWithTxns = <String>{};

  /// Current (book) balance per wallet = opening balance ± transactions.
  /// This is what the UI shows, not [WalletEntity.balance] (the opening amount).
  final RxMap<String, int> _bookBalances = <String, int>{}.obs;

  final RxMap<String, InvestmentStats> _investmentStats =
      <String, InvestmentStats>{}.obs;
  final RxMap<String, InvestmentStats> _monthlyInvestmentStats =
      <String, InvestmentStats>{}.obs;

  bool _hasTransactionDataDirty = true;

  final CoalescedLoad _loads = CoalescedLoad();

  @override
  void onInit() {
    super.onInit();
    ever(
      CurrencyConstants.onCurrencyChanged,
      (_) => loadWallets(forceRefresh: true),
    );
  }

  @override
  void onReady() {
    super.onReady();
    loadWallets();
  }

  void toggleEditMode() => hasEditMode.toggle();

  void toggleBalanceVisibility() => hasBalanceVisible.toggle();

  void setNavIndex(int index) => currentNavIndex.value = index;

  bool walletHasTransactions(String id) => _walletsWithTxns.contains(id);

  int bookBalanceOf(String id) =>
      _bookBalances[id] ??
      wallets.firstWhereOrNull((w) => w.id == id)?.balance ??
      0;

  int displayBookBalanceOf(String id) =>
      displayBalances[id] ?? bookBalanceOf(id);

  InvestmentStats investmentStatsOf(String id) =>
      _investmentStats[id] ?? (contributed: 0, returned: 0);

  InvestmentStats monthlyInvestmentStatsOf(String id) =>
      _monthlyInvestmentStats[id] ?? (contributed: 0, returned: 0);

  List<WalletEntity> get liquidWallets => WalletOrdering.liquid(wallets);

  List<WalletEntity> get recentLiquidWallets =>
      WalletOrdering.recentLiquid(wallets);

  List<WalletEntity> get investmentWallets =>
      WalletOrdering.investment(wallets);

  List<WalletEntity> get recentInvestmentWallets =>
      WalletOrdering.recentInvestment(wallets);

  bool canDeleteWallet(WalletEntity wallet) =>
      !WalletDeletionRule.isProtected(wallet);

  /// Marks the transaction data dirty so the next [loadWallets] will recompute derived balances.
  void markDirty() {
    '[WalletController] 🧹 Wallet transaction data marked dirty'.Log(
      'WalletController',
    );
    _hasTransactionDataDirty = true;
  }

  /// Reloads wallets and their derived book balances.
  ///
  /// Calls overlap often (several screens refresh after one save). While a
  /// load runs, further calls share one follow-up load instead of starting
  /// their own. The follow-up rebuilds balances only if [markDirty] was
  /// called after the running load read the transactions, so one change
  /// costs one rebuild.
  Future<void> loadWallets({
    bool showLoading = true,
    bool forceRefresh = false,
  }) => _loads.request(
    (isFollowUp) => _load(
      showLoading: showLoading && !isFollowUp,
      forceRefresh: forceRefresh && !isFollowUp,
    ),
  );

  Future<void> _load({
    required bool showLoading,
    required bool forceRefresh,
  }) async {
    if (showLoading) layoutStatus.value = CcLayoutStatus.loading;

    final result = await _loadOverview();
    if (result.isError()) {
      errorMessage.value = result.tryGetError()!.message;
      layoutStatus.value = CcLayoutStatus.error;
      return;
    }
    final (:settings, wallets: list) = result.tryGetSuccess()!;
    hasVip.value = settings.hasVipAccess;
    final currencyChanged = currencyCode.value != settings.currencyCode;
    currencyCode.value = settings.currencyCode;

    if (_hasTransactionDataDirty ||
        forceRefresh ||
        currencyChanged ||
        wallets.isEmpty) {
      '[WalletController] 🔄 Rebuilding derived balances | dirty=$_hasTransactionDataDirty | force=$forceRefresh | currencyChanged=$currencyChanged | empty=${wallets.isEmpty}'
          .Log('WalletController');
      // Cleared before the ledger reads transactions: a markDirty() from here
      // on means data this build may miss, so the follow-up load rebuilds.
      _hasTransactionDataDirty = false;
      try {
        final snapshot = await _ledger.build(list, currencyCode.value);
        _walletsWithTxns
          ..clear()
          ..addAll(snapshot.walletsWithTransactions);
        _bookBalances.assignAll(snapshot.bookBalances);
        _investmentStats.assignAll(snapshot.investmentStats);
        _monthlyInvestmentStats.assignAll(snapshot.monthlyInvestmentStats);
      } catch (_) {
        _hasTransactionDataDirty = true;
        rethrow;
      }
    }
    wallets.assignAll(list);
    displayBalances.assignAll(
      await _ledger.displayBalances(list, bookBalanceOf, currencyCode.value),
    );
    recalculateTotals();

    layoutStatus.value = CcLayoutStatus.success;
  }

  /// Sets [id]'s book balance (used by the wallet edits).
  void applyBookBalance(String id, int balance) => _bookBalances[id] = balance;

  /// Drops what is cached for a deleted wallet.
  void forgetWallet(String id) {
    _walletsWithTxns.remove(id);
    _bookBalances.remove(id);
  }
}
