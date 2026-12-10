import 'package:auto_route/auto_route.dart';
import 'package:cc_sdk/export_cc_sdk.dart' hide getIt;
import 'package:cc_sdk_ui/export_cc_sdk_ui.dart';
import 'package:domain_features/core/contracts/financial_refresh_provider.dart';
import 'package:domain_features/core/contracts/user_level_provider.dart';
import 'package:domain_features/core/domain/entities/liability_entity.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:injectable/injectable.dart';

import '../../../../core/constant/currency_constants.dart';
import '../../../../core/di/di.dart';
import '../../../../core/get_x/prj_get_controller.dart';
import '../../../../core/navigation/domain_router.gr.dart';
import '../../../budget_limit/domain/entities/budget_insights_entity.dart';
import '../../../budget_limit/domain/usecases/get_budget_insights_usecase.dart';
import '../../../budget_limit/presentation/get_x/budget_limit_controller.dart';
import '../../../firestore/financial_data_sync_service.dart';
import '../../../liability/domain/entities/liability_balance_entity.dart';
import '../../../liability/domain/usecases/get_liability_balances_usecase.dart';
import '../../../liability/presentation/widgets/add_liability_sheet.dart';
import '../../../wallet/presentation/get_x/wallet_controller.dart';
import '../../../wallet/presentation/widgets/add_investment_sheet.dart';
import '../../../wallet/presentation/widgets/add_liquid_sheet.dart';

export 'budget_allocation_wallet_actions.dart';

@lazySingleton
class BudgetAllocationController extends PrjGetController {
  BudgetAllocationController(
    this.walletController,
    this.budgetLimitController,
    this._getLiabilityBalances,
    this.userLevel,
    this._getBudgetInsights,
    this.financialRefresh,
  );

  final FinancialRefreshProvider financialRefresh;

  final WalletController walletController;
  final BudgetLimitController budgetLimitController;
  final GetLiabilityBalancesUseCase _getLiabilityBalances;
  final UserLevelProvider userLevel;
  final GetBudgetInsightsUseCase _getBudgetInsights;

  final RxInt liabilityBalance = 0.obs;
  final RxInt borrowBalance = 0.obs;
  final RxInt lendBalance = 0.obs;
  final RxList<LiabilityBalanceEntity> liabilityBalances =
      <LiabilityBalanceEntity>[].obs;

  /// Whether the Lend card is currently in front in the Liability section.
  final RxBool hasLendSectionFront = false.obs;

  void toggleLiabilityCardStack() {
    hasLendSectionFront.toggle();
  }

  List<LiabilityBalanceEntity> get borrowBalances =>
      liabilityBalances.where((b) => b.liability.hasBorrow).toList();

  List<LiabilityBalanceEntity> get lendBalances =>
      liabilityBalances.where((b) => !b.liability.hasBorrow).toList();

  /// Phase 3.4 "AI Actions" — null while loading/on error, in which case the
  /// insights panel simply doesn't render (see [BudgetInsightsEntity.hasAnything]).
  final Rx<BudgetInsightsEntity?> insights = Rx<BudgetInsightsEntity?>(null);

  void navigateToInvestmentList(BuildContext context) {
    context.router.push(InvestmentListRoute());
  }

  void navigateToLiabilityList(BuildContext context) {
    context.router.push(LiabilityGridRoute());
  }

  void navigateToLendList(BuildContext context) {
    context.router.push(LendListRoute());
  }

  void openAddWallet(BuildContext context) {
    CcAdaptiveBottomSheet.show<void>(
      context: context,
      builder: (_) => const AddLiquidSheet(),
    );
  }

  void openAddInvestment(BuildContext context) {
    CcAdaptiveBottomSheet.show<void>(
      context: context,
      builder: (_) => const AddInvestmentSheet(),
    );
  }

  void openAddLiability(BuildContext context, {String? initialDirection}) {
    final direction =
        initialDirection ??
        (hasLendSectionFront.value
            ? LiabilityDirection.lend
            : LiabilityDirection.borrow);
    AddLiabilitySheet.show(
      context,
      initialDirection: direction,
      showDirectionToggle: false,
    );
  }

  void openLiabilityActions(
    BuildContext context,
    LiabilityBalanceEntity balance,
  ) {
    // TODO(Huy): Implement liability edit/delete actions similar to wallet actions
    // For now, navigate to liability list for details
    navigateToLiabilityList(context);
  }

  @override
  void onInit() {
    super.onInit();
    // Ensure dependent controllers are registered in GetX for child widgets
    if (!Get.isRegistered<WalletController>()) {
      Get.put(walletController);
    }
    if (!Get.isRegistered<BudgetLimitController>()) {
      Get.put(budgetLimitController);
    }
    ever(CurrencyConstants.onCurrencyChanged, (_) => loadAll());
  }

  @override
  void onReady() {
    super.onReady();
    loadAll();
  }

  /// Pull-to-refresh: fetches the newest cloud state, then re-renders.
  ///
  /// Re-reading the local Hive cache alone would make a manual refresh a no-op
  /// for anything synced from another device. [pullFromFirestore] merges the
  /// remote state into Hive and refreshes the live controllers itself, so this
  /// must not also call [loadAll] — that would run every load twice.
  Future<void> refreshFromCloud() async {
    await getIt<FinancialDataSyncService>().pullFromFirestore();
  }

  Future<void> loadAll({bool showLoading = true}) async {
    if (showLoading) {
      layoutStatus.value = CcLayoutStatus.loading;
    }

    try {
      // Parallelize loading to satisfy Law 5 (Clean Bootstrap Integrity - parallelize)
      await Future.wait([
        walletController.loadWallets(showLoading: showLoading),
        budgetLimitController.loadBudgets(),
        loadLiabilities(),
        userLevel.refresh(),
        loadInsights(),
      ]);

      // Aggregate status: if either fails, we could show error
      if (walletController.layoutStatus.value == CcLayoutStatus.error) {
        errorMessage.value = walletController.errorMessage.value;
        layoutStatus.value = CcLayoutStatus.error;
      } else if (budgetLimitController.layoutStatus.value ==
          CcLayoutStatus.error) {
        errorMessage.value = budgetLimitController.errorMessage.value;
        layoutStatus.value = CcLayoutStatus.error;
      } else {
        layoutStatus.value = CcLayoutStatus.success;
      }
    } catch (e) {
      if (kDebugMode) {
        'Error loading budget allocation: $e'.Log();
      }
      errorMessage.value = e.toString();
      layoutStatus.value = CcLayoutStatus.error;
    }
  }

  /// Phase 3.4 budget insights (pacing/penalty/deficit/anomaly warnings) for
  /// the allocation page's insights panel. Failures are swallowed like
  /// [loadLiabilities] — an insights fetch error shouldn't blank out the
  /// wallets/budgets sections too.
  Future<void> loadInsights() async {
    final result = await _getBudgetInsights.call();
    result.when((success) => insights.value = success, (_) {});
  }

  /// Sums outstanding borrow-direction liabilities for the "Nợ phải trả" banner.
  /// Failures are swallowed rather than folded into [layoutStatus] — a liability
  /// fetch error shouldn't blank out the wallets/budgets sections too.
  Future<void> loadLiabilities() async {
    final result = await _getLiabilityBalances();
    result.when((balances) async {
      final targetCurrency = walletController.currencyCode.value;
      final unique = <String, LiabilityBalanceEntity>{};
      int newBorrow = 0;
      int newLend = 0;

      for (final b in balances) {
        final convPrincipal = await walletController.conversionService
            .convertAmount(
              amount: b.liability.principalAmount,
              fromCurrency: b.liability.currencyCode,
              toCurrency: targetCurrency,
            );
        final convertedPrincipal =
            convPrincipal.tryGetSuccess() ?? b.liability.principalAmount;

        final convOutstanding = await walletController.conversionService
            .convertAmount(
              amount: b.outstandingBalance,
              fromCurrency: b.liability.currencyCode,
              toCurrency: targetCurrency,
            );
        final convertedOutstanding =
            convOutstanding.tryGetSuccess() ?? b.outstandingBalance;

        final updatedLiability = b.liability.copyWith(
          principalAmount: convertedPrincipal,
          currencyCode: targetCurrency,
        );

        final convertedBalanceEntity = LiabilityBalanceEntity(
          liability: updatedLiability,
          outstandingBalance: convertedOutstanding,
        );

        unique[b.liability.id] = convertedBalanceEntity;

        if (convertedOutstanding != 0 && !b.hasSettled) {
          if (b.liability.hasBorrow) {
            newBorrow += convertedOutstanding;
          } else {
            newLend += convertedOutstanding;
          }
        }
      }

      final sorted = unique.values.toList()
        ..sort(
          (a, b) => b.liability.updatedAt.compareTo(a.liability.updatedAt),
        );
      liabilityBalances.assignAll(sorted);

      borrowBalance.value = newBorrow;
      lendBalance.value = newLend;
      liabilityBalance.value = newBorrow - newLend;

      // Refresh transaction form if it's already active
      financialRefresh.refreshBorrowForm();
    }, (error) {});
  }
}
