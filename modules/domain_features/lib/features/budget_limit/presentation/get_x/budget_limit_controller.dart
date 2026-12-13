import 'package:cc_sdk_ui/export_cc_sdk_ui.dart';
import 'package:flutter/cupertino.dart';
import 'package:get/get.dart';
import 'package:injectable/injectable.dart';

import '../../../../core/constant/currency_constants.dart';
import '../../../../core/contracts/category_change_provider.dart';
import '../../../../core/exchange_rates/currency_conversion_service.dart';
import '../../../../core/get_x/prj_get_controller.dart';
import '../../../profile/domain/usecases/get_profile_settings_usecase.dart';
import '../../domain/entities/budget_limit_stats_entity.dart';
import '../../domain/usecases/create_budget_limit_usecase.dart';
import '../../domain/usecases/delete_budget_limit_usecase.dart';
import '../../domain/usecases/get_budget_limit_stats_usecase.dart';
import '../../domain/usecases/update_budget_limit_orders_usecase.dart';
import '../../domain/usecases/update_budget_limit_usecase.dart';

@lazySingleton
class BudgetLimitController extends PrjGetController {
  BudgetLimitController(
    this._getBudgetStats,
    this._createBudget,
    this._updateBudget,
    this._updateBudgetOrders,
    this._deleteBudget,
    this._conversionService,
    this._getProfileSettings,
    this._categoryChanges,
  );

  final GetBudgetLimitStatsUseCase _getBudgetStats;
  final CreateBudgetLimitUseCase _createBudget;
  final UpdateBudgetLimitUseCase _updateBudget;
  final UpdateBudgetLimitOrdersUseCase _updateBudgetOrders;
  final DeleteBudgetLimitUseCase _deleteBudget;
  final CurrencyConversionService _conversionService;
  final GetProfileSettingsUseCase _getProfileSettings;
  final CategoryChangeProvider _categoryChanges;

  final RxList<BudgetLimitStatsEntity> budgets = <BudgetLimitStatsEntity>[].obs;
  final RxBool hasEditMode = false.obs;

  void toggleEditMode() => hasEditMode.toggle();

  void onCloseEditMode(BuildContext context) {
    hasEditMode.value = false;
    Navigator.of(context).pop();
  }

  @override
  void onInit() {
    super.onInit();
    _categoryChanges.addChangeListener(loadBudgets);
    ever(CurrencyConstants.onCurrencyChanged, (_) => loadBudgets());
  }

  @override
  void onClose() {
    _categoryChanges.removeChangeListener(loadBudgets);
    super.onClose();
  }

  @override
  void onReady() {
    super.onReady();
    loadBudgets();
  }

  /// Fetches budgets and their computed spend.
  ///
  /// Pass [showLoading] as false for background refreshes (e.g. re-opening the
  /// tab) so already-loaded data isn't replaced by a full-screen loader.
  Future<void> loadBudgets() async {
    layoutStatus.value = CcLayoutStatus.loading;

    final result = await _getBudgetStats.call();
    result.when(
      (success) async {
        final settings = await _getProfileSettings.call();
        final targetCurrency = settings.currencyCode;

        final convertedStats = <BudgetLimitStatsEntity>[];
        for (final stat in success) {
          final convLimit = await _conversionService.convertAmount(
            amount: stat.budget.limit,
            fromCurrency: stat.budget.currencyCode,
            toCurrency: targetCurrency,
          );
          final convertedLimit = convLimit.tryGetSuccess() ?? stat.budget.limit;

          final convSpent = await _conversionService.convertAmount(
            amount: stat.spent,
            fromCurrency: stat.budget.currencyCode,
            toCurrency: targetCurrency,
          );
          final convertedSpent = convSpent.tryGetSuccess() ?? stat.spent;

          final updatedBudget = stat.budget.copyWith(
            limit: convertedLimit,
            currencyCode: targetCurrency,
          );

          convertedStats.add(
            stat.copyWith(budget: updatedBudget, spent: convertedSpent),
          );
        }

        budgets.assignAll(convertedStats);
        layoutStatus.value = CcLayoutStatus.success;
      },
      (error) {
        errorMessage.value = error.message;
        layoutStatus.value = CcLayoutStatus.error;
      },
    );
  }

  /// Returns null on success, or an error message to surface to the user.
  Future<String?> createBudget(CreateBudgetLimitParams params) async {
    final result = await _createBudget.call(params);
    return result.when((_) {
      loadBudgets();
      return null;
    }, (error) => error.message);
  }

  Future<String?> updateBudget(
    String id, {
    String? name,
    int? limit,
    bool? hasFixedPrice,
  }) async {
    final result = await _updateBudget.call(
      id,
      name: name,
      limit: limit,
      hasFixedPrice: hasFixedPrice,
    );
    return result.when((_) {
      loadBudgets();
      return null;
    }, (error) => error.message);
  }

  /// Moves the budget at [oldIndex] to [newIndex] (ReorderableListView
  /// semantics) — optimistic UI update, then persisted.
  Future<void> reorder(int oldIndex, int newIndex) async {
    if (newIndex > oldIndex) newIndex -= 1;
    if (oldIndex == newIndex) return;

    final item = budgets.removeAt(oldIndex);
    budgets.insert(newIndex, item);

    final result = await _updateBudgetOrders.call(
      budgets.map((s) => s.budget.id).toList(),
    );
    result.when((_) {}, (error) {
      errorMessage.value = error.message;
      loadBudgets();
    });
  }

  /// Swaps positions of the budgets at [fromIndex] and [toIndex] (grid drag-to-reorder).
  Future<void> swapBudgets(int fromIndex, int toIndex) async {
    if (fromIndex == toIndex) return;
    if (fromIndex < 0 || toIndex < 0) return;
    if (fromIndex >= budgets.length || toIndex >= budgets.length) return;

    final tmp = budgets[fromIndex];
    budgets[fromIndex] = budgets[toIndex];
    budgets[toIndex] = tmp;

    final result = await _updateBudgetOrders.call(
      budgets.map((s) => s.budget.id).toList(),
    );
    result.when((_) {}, (error) {
      errorMessage.value = error.message;
      loadBudgets();
    });
  }

  Future<void> deleteBudget(String id) async {
    final result = await _deleteBudget.call(id);
    result.when(
      (_) => loadBudgets(),
      (error) => errorMessage.value = error.message,
    );
  }
}
