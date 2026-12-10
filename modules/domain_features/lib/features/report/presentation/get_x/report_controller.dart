import 'package:cc_sdk_ui/export_cc_sdk_ui.dart';
import 'package:domain_features/core/contracts/user_level_provider.dart';
import 'package:domain_features/core/domain/entities/transaction_entity.dart';
import 'package:domain_features/core/domain/entities/wallet_entity.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:injectable/injectable.dart';

import '../../../../core/ai/ai_fallback_preference_datasource.dart';
import '../../../../core/constant/currency_constants.dart';
import '../../../../core/get_x/prj_get_controller.dart';
import '../../../transaction/domain/services/reconciled_period_lock.dart';
import '../../../wallet/domain/repositories/wallet_repository.dart';
import '../../domain/entities/ai_advice_entity.dart';
import '../../domain/entities/category_spending_entity.dart';
import '../../domain/entities/financial_runway_entity.dart';
import '../../domain/entities/trend_data_entity.dart';
import '../../domain/report_range.dart';
import '../widgets/report_filter_picker_sheet.dart';
import 'report_ai_advice.dart';
import 'report_data_loader.dart';
import 'report_filter_type.dart';

export 'report_filter_type.dart';

@injectable
class ReportController extends PrjGetController {
  ReportController(
    this._loader,
    this._walletRepository,
    this.userLevel,
    this._advice,
    this.aiPreferences,
    this._periodLock,
  );

  final AiFallbackPreferenceDataSource aiPreferences;
  final ReconciledPeriodLock _periodLock;

  final WalletRepository _walletRepository;
  final ReportAiAdvice _advice;
  final UserLevelProvider userLevel;
  final ReportDataLoader _loader;

  @override
  void onInit() {
    super.onInit();
    ever(CurrencyConstants.onCurrencyChanged, (_) => load());
  }

  final RxList<WalletEntity> wallets = <WalletEntity>[].obs;

  Future<void> loadWallets() async {
    final result = await _walletRepository.getWallets();
    result.when((walletList) => wallets.assignAll(walletList), (_) {});
  }

  Future<void> openFilterPicker(BuildContext context) async {
    final result = await ReportFilterPickerSheet.show(
      context,
      wallets: wallets,
      selectedWalletId: filterWalletId.value,
      selectedType: filterType.value,
    );

    if (result == null) return;

    filterType.value = result.type;

    if (result.walletId == null || result.walletId!.isEmpty) {
      clearWalletFilter();
    } else {
      final wallet = wallets.firstWhereOrNull((w) => w.id == result.walletId);
      if (wallet != null) {
        setWalletFilter(wallet.id, wallet.name);
        load(showLoading: false);
      }
    }
  }

  final Rx<ReportRange> range = ReportRange.weekly.obs;
  final RxInt navigationOffset = 0.obs;
  final Rx<ReportFilterType> filterType = ReportFilterType.all.obs;
  final RxnString filterWalletId = RxnString();
  final RxnString filterWalletName = RxnString();

  final GlobalKey dailyDetailKey = GlobalKey();
  bool _pendingScrollToDaily = false;

  final RxBool hasHeaderHidden = false.obs;
  final RxBool hasEditMode = false.obs;

  /// Books closed up to here (latest reconciliation): no edit/delete before it.
  final Rxn<DateTime> reconciledUntil = Rxn<DateTime>();

  void toggleEditMode() {
    hasEditMode.toggle();
  }

  final ScrollController scrollController = ScrollController();

  void onScroll(ScrollNotification notification) {
    if (notification is ScrollUpdateNotification) {
      hasHeaderHidden.value = notification.metrics.pixels > 8;
    }
  }

  void onBack(BuildContext context) {
    if (hasEditMode.value) {
      hasEditMode.value = false;
    } else {
      Navigator.of(context).pop();
    }
  }

  final RxList<CategorySpendingEntity> spending =
      <CategorySpendingEntity>[].obs;
  final Rx<TrendDataEntity?> trendData = Rx<TrendDataEntity?>(null);
  final Rx<FinancialRunwayEntity?> runway = Rx<FinancialRunwayEntity?>(null);
  final Rx<TrendDataEntity?> investmentTrend = Rx<TrendDataEntity?>(null);
  final Rx<TrendDataEntity?> liabilityTrend = Rx<TrendDataEntity?>(null);

  final Rx<AiAdviceEntity?> aiAdvice = Rx<AiAdviceEntity?>(null);
  final RxBool hasGeneratingAdvice = false.obs;
  final RxnString aiAdviceErrorKey = RxnString();

  int get rangeExpense => spending.fold<int>(0, (sum, s) => sum + s.amount);

  List<TransactionEntity> get dailyListTransactions {
    var combined = <TransactionEntity>[
      ...?trendData.value?.transactions,
      ...?investmentTrend.value?.transactions,
      ...?liabilityTrend.value?.transactions,
    ];

    combined = combined.where(filterType.value.matches).toList();

    combined.sort((a, b) => b.sortKey.compareTo(a.sortKey));

    return combined;
  }

  bool get hasDailyTransactions =>
      dailyListTransactions.any((tx) => tx.amount != 0);

  bool get canNext => navigationOffset.value > 0;

  bool get canPrevious {
    if (range.value == ReportRange.monthly) return navigationOffset.value < 4;
    if (range.value == ReportRange.yearly) return navigationOffset.value < 1;
    return false;
  }

  @override
  void onReady() {
    super.onReady();
    hasEditMode.value = false;
    load();
    loadWallets();
  }

  @override
  void onClose() {
    hasEditMode.value = false;
    scrollController.dispose();
    super.onClose();
  }

  Future<void> generateAiAdvice(BuildContext context) async {
    if (!userLevel.status.hasVip) return;
    if (hasGeneratingAdvice.value) return;
    hasGeneratingAdvice.value = true;
    aiAdviceErrorKey.value = null;

    final result = await _advice.generate(
      context,
      transactions: dailyListTransactions,
      preferences: aiPreferences,
    );
    if (isClosed) return;
    hasGeneratingAdvice.value = false;
    if (result.errorKey != null) aiAdviceErrorKey.value = result.errorKey;
    if (result.advice != null) aiAdvice.value = result.advice;
    if (result.isFresh) scrollToAiAdvice();
  }

  void scrollToAiAdvice() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (scrollController.hasClients &&
          scrollController.positions.isNotEmpty) {
        for (final position in scrollController.positions) {
          position.animateTo(
            position.maxScrollExtent,
            duration: const Duration(milliseconds: 500),
            curve: Curves.easeOutCubic,
          );
        }
      }
    });
  }

  void setWalletFilter(String walletId, String walletName) {
    filterWalletId.value = walletId;
    filterWalletName.value = walletName;
  }

  void clearWalletFilter() {
    filterWalletId.value = null;
    filterWalletName.value = null;
    load(showLoading: false);
  }

  void requestScrollToDaily() {
    _pendingScrollToDaily = true;
  }

  void selectRange(ReportRange next) {
    if (range.value == next) return;
    range.value = next;
    navigationOffset.value = 0;
    load(showLoading: false);
  }

  void nextPeriod() {
    if (canNext) {
      navigationOffset.value--;
      load(showLoading: false);
    }
  }

  void previousPeriod() {
    if (canPrevious) {
      navigationOffset.value++;
      load(showLoading: false);
    }
  }

  Future<void> load({bool showLoading = true}) async {
    if (showLoading) {
      layoutStatus.value = CcLayoutStatus.loading;
    }

    final data = await _loader.load(
      range: range.value,
      offset: navigationOffset.value,
      walletId: filterWalletId.value,
    );
    final spendingResult = data.spendingResult;
    if (spendingResult.isError()) {
      errorMessage.value = spendingResult.tryGetError()!.title;
      layoutStatus.value = CcLayoutStatus.error;
      return;
    }

    spending.assignAll(spendingResult.tryGetSuccess()!);
    trendData.value = data.trend;
    runway.value = data.runway;
    reconciledUntil.value = await _periodLock.lockedUntil();
    investmentTrend.value = data.investmentTrend;
    liabilityTrend.value = data.liabilityTrend;

    layoutStatus.value = CcLayoutStatus.success;

    _loadCachedAdviceIfAvailable();

    if (_pendingScrollToDaily) {
      _pendingScrollToDaily = false;
      _scrollToDailyDetail();
    }
  }

  Future<void> _loadCachedAdviceIfAvailable() async {
    if (!userLevel.status.hasVip) return;
    final cached = await _advice.cachedFor(dailyListTransactions);
    if (cached != null && !isClosed) aiAdvice.value = cached;
  }

  void _scrollToDailyDetail([int attemptsLeft = 20]) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final ctx = dailyDetailKey.currentContext;
      if (ctx != null) {
        Scrollable.ensureVisible(
          ctx,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      } else if (attemptsLeft > 0) {
        _scrollToDailyDetail(attemptsLeft - 1);
      }
    });
  }
}
