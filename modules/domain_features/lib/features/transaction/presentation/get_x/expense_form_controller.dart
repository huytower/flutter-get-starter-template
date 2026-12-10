import 'dart:async';

import 'package:domain_features/core/contracts/guideline_provider.dart';
import 'package:domain_features/core/domain/entities/transaction_entity.dart';
import 'package:domain_features/features/budget_limit/export_budget_limit.dart';
import 'package:domain_features/features/category/export_category.dart';
import 'package:domain_features/features/profile/domain/entities/profile_settings_entity.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:injectable/injectable.dart';

import '../../../../core/constant/currency_constants.dart';
import '../../../../core/constant/money_constants.dart';
import '../../../../core/di/di.dart';
import '../models/unified_category_item.dart';
import 'expense_category_items.dart';
import 'expense_category_scroll.dart';
import 'expense_category_selection.dart';
import 'expense_submit.dart';
import 'expense_suggestions.dart';
import 'quick_entry_batch_session.dart';
import 'quick_entry_handler.dart';
import 'quick_entry_session.dart';
import 'smart_suggestion_source.dart';
import 'suggestion_prefill_mixin.dart';
import 'transaction_form_controller.dart';
import 'transaction_saver.dart';
import 'transaction_suggestion_sources.dart';

@injectable
class ExpenseFormController extends TransactionFormController
    with
        SuggestionPrefillMixin,
        ExpenseSuggestions,
        ExpenseCategoryScroll,
        ExpenseCategorySelection,
        ExpenseSubmit,
        WidgetsBindingObserver
    implements SmartSuggestionSource {
  ExpenseFormController(
    this._getCategories,
    this.guidelineProvider,
    this.quickEntryHandler,
    this.suggestionSources,
    this.saver,
  );

  @override
  final TransactionSuggestionSources suggestionSources;

  final QuickEntryHandler quickEntryHandler;

  @override
  late final QuickEntrySession quickEntry = QuickEntryBatchSession(
    this,
    quickEntryHandler,
  );

  @override
  final GuidelineProvider guidelineProvider;

  @override
  final TransactionSaver saver;

  @override
  Future<ProfileSettingsEntity> loadProfileSettings() =>
      saver.profileSettings();
  final GetCategoriesUseCase _getCategories;

  // Use getIt for additional dependencies to avoid DI module mismatches
  // until a full build_runner run is completed.
  GetBudgetLimitStatsUseCase get _getBudgetStats =>
      getIt<GetBudgetLimitStatsUseCase>();

  @override
  String get quickEntryCategoryType => CategoryType.expense;

  @override
  final Rx<CategoryEntity?> selectedCategory = Rx<CategoryEntity?>(null);
  @override
  final Rx<BudgetLimitEntity?> selectedBudget = Rx<BudgetLimitEntity?>(null);

  @override
  final RxList<UnifiedCategoryItem> unifiedItems = <UnifiedCategoryItem>[].obs;
  final RxBool hasLoadingUnified = false.obs;

  @override
  final ScrollController categoryScrollController = ScrollController();

  @override
  final RxInt categoryKey = 0.obs;

  final RxList<CategoryEntity> _cachedCategories = <CategoryEntity>[].obs;
  final RxBool hasLoadingCategories = false.obs;

  @override
  final Rx<String?> pendingPrefillCategoryId = Rx<String?>(null);

  final RxList<int> quickAmounts = RxList<int>(MoneyConstants.quickAmounts);

  @override
  void onTabActivated() {
    loadSuggestions();
    refreshTimeBasedSuggestion();
    refreshLocationSuggestion();
    restoreActiveTabSuggestions();
  }

  @override
  void onTabDeactivated() {
    hideSuggestionsWhileInactive();
  }

  Future<void> loadSuggestions() async {
    final settings = await saver.profileSettings();
    currencyCode.value = settings.currencyCode;
    final suggestions = MoneyConstants.getExpenseSuggestions(
      settings.birthYear,
      currencyCode: currencyCode.value,
    );
    quickAmounts.assignAll(suggestions);
  }

  @override
  bool get canSubmit =>
      selectedCategory.value != null &&
      selectedWalletId.value != null &&
      amountStr.value != '0' &&
      amountStr.value.isNotEmpty;

  @override
  void onInit() {
    super.onInit();
    _loadAll();

    noteController.addListener(onNoteChanged);
    quickEntry.initQuickEntry();
    // Location suggestions refresh when the app resumes.
    WidgetsBinding.instance.addObserver(this);
    ever(CurrencyConstants.onCurrencyChanged, (_) => loadSuggestions());

    // Handle AI category suggestions by resolving to a budget or category
    ever(pendingPrefillCategoryId, resolvePrefilledCategory);

    if (Get.isRegistered<BudgetLimitController>()) {
      ever(
        Get.find<BudgetLimitController>().budgets,
        (_) => _rebuildUnifiedItems(),
      );
    }

    // Refresh when language changes to re-evaluate budget name translations
    ever(
      CategorySettingsController.onCategoriesChanged,
      (_) => _rebuildUnifiedItems(),
    );

    // Auto-scroll when selection changes
    everAll([selectedCategory, selectedBudget], (_) => scrollToSelected());
  }

  Future<void> _loadAll() async {
    hasLoadingCategories.value = true;
    hasLoadingUnified.value = true;

    try {
      await _loadCategories();
      await loadSuggestions();
      await loadRecentExpenses();
      await _rebuildUnifiedItems();
    } catch (_) {
    } finally {
      hasLoadingCategories.value = false;
      hasLoadingUnified.value = false;
    }

    refreshTimeBasedSuggestion();

    if (hasEditing && editingTransaction != null) {
      resolveCategoryForEdit(editingTransaction!);
    } else if (unifiedItems.isNotEmpty &&
        selectedBudget.value == null &&
        selectedCategory.value == null &&
        !hasEditing &&
        quickEntry.quickEntryController.text.isEmpty) {
      selectFirstCard();
    }
  }

  @override
  void loadForEdit(TransactionEntity transaction) {
    super.loadForEdit(transaction);
    resolveCategoryForEdit(transaction);
  }

  Future<void> _rebuildUnifiedItems() async {
    // Track selected items before rebuild to preserve scroll position
    final selectedCategoryId = selectedCategory.value?.id;
    final selectedBudgetId = selectedBudget.value?.id;

    final result = await _getCategories();
    final allCats = result.tryGetSuccess() ?? [];
    final expenseCats = allCats
        .where((c) => c.type == CategoryType.expense && c.hasEnabled)
        .toList();

    List<BudgetLimitStatsEntity> currentBudgets = [];
    if (Get.isRegistered<BudgetLimitController>()) {
      currentBudgets = Get.find<BudgetLimitController>().budgets;
    } else {
      final statsResult = await _getBudgetStats.call();
      currentBudgets = statsResult.tryGetSuccess() ?? [];
    }

    // Check if selected category/budget still exists and is enabled
    final selectedCategoryStillExists = expenseCats.any(
      (c) => c.id == selectedCategoryId,
    );
    final selectedBudgetStillExists = currentBudgets.any(
      (b) => b.budget.id == selectedBudgetId,
    );

    if (!selectedCategoryStillExists && selectedCategoryId != null) {
      selectedCategory.value = null;
    }
    if (!selectedBudgetStillExists && selectedBudgetId != null) {
      selectedBudget.value = null;
    }

    // Clear old keys that are no longer in the new list
    final newIds = <String>{};
    for (final c in expenseCats) {
      newIds.add('cat_${c.id}');
    }
    for (final b in currentBudgets) {
      newIds.add('budget_${b.budget.id}');
    }
    pruneItemKeys(newIds);

    final settings = await saver.profileSettings();
    final items = ExpenseCategoryItems.build(
      expenseCats: expenseCats,
      budgets: currentBudgets,
      recentExpenses: recentExpenses,
      lastRecordedCatTime: lastRecordedCatTime,
      lastRecordedBudgetTime: lastRecordedBudgetTime,
      birthYear: settings.birthYear,
    );
    unifiedItems.assignAll(items);

    restoreBudgetForSelectedCategory(items);
    // Scroll to the selected item after a rebuild if it still exists
    scrollAfterRebuild(
      selectedStillExists:
          selectedBudgetStillExists || selectedCategoryStillExists,
    );
  }

  Future<void> _loadCategories() async {
    final result = await _getCategories();
    result.when((categories) {
      _cachedCategories.assignAll(categories);
    }, (error) {});
  }

  CategoryEntity? getCachedCategoryById(String id) {
    return _cachedCategories.firstWhereOrNull((c) => c.id == id);
  }

  @override
  void onClose() {
    disposeSuggestions();
    noteController.removeListener(onNoteChanged);
    categoryScrollController.dispose();
    WidgetsBinding.instance.removeObserver(this);
    quickEntry.disposeQuickEntry();
    super.onClose();
  }

  @override
  Future<void> onReset() async {
    selectedCategory.value = null;
    selectedBudget.value = null;
    resetSuggestions();
    quickEntry.resetQuickEntry();
    refreshTimeBasedSuggestion();
    categoryKey.value++;
    await _rebuildUnifiedItems();
  }

  @override
  void applySuggestedCategory(String categoryId) {
    pendingPrefillCategoryId.value = categoryId;
    categoryKey.value++;
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    super.didChangeAppLifecycleState(state);
    if (state == AppLifecycleState.resumed) {
      refreshLocationIfMoved();
    }
  }
}
