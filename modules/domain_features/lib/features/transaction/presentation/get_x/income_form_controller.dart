import 'dart:async';

import 'package:cc_sdk_data/export_cc_sdk_data.dart';
import 'package:domain_features/core/domain/entities/transaction_entity.dart';
import 'package:domain_features/features/category/export_category.dart';
import 'package:domain_features/features/profile/domain/entities/profile_settings_entity.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:injectable/injectable.dart';

import '../../../../core/constant/currency_constants.dart';
import '../../../../core/constant/money_constants.dart';
import '../../domain/repositories/transaction_repository.dart';
import '../models/unified_category_item.dart';
import 'income_category_items.dart';
import 'income_category_scroll.dart';
import 'income_submit.dart';
import 'income_suggestions.dart';
import 'quick_entry_batch_session.dart';
import 'quick_entry_handler.dart';
import 'quick_entry_session.dart';
import 'smart_suggestion_source.dart';
import 'suggestion_prefill_mixin.dart';
import 'transaction_form_controller.dart';
import 'transaction_saver.dart';
import 'transaction_suggestion_sources.dart';

@injectable
class IncomeFormController extends TransactionFormController
    with
        SuggestionPrefillMixin,
        IncomeSuggestions,
        IncomeCategoryScroll,
        IncomeSubmit
    implements SmartSuggestionSource {
  IncomeFormController(
    this._transactionRepository,
    this._getCategories,
    this.quickEntryHandler,
    this.suggestionSources,
    this.saver,
  );

  @override
  final TransactionSuggestionSources suggestionSources;

  @override
  final TransactionSaver saver;

  @override
  Future<ProfileSettingsEntity> loadProfileSettings() =>
      saver.profileSettings();


  final QuickEntryHandler quickEntryHandler;

  @override
  late final QuickEntrySession quickEntry = QuickEntryBatchSession(
    this,
    quickEntryHandler,
  );

  final TransactionRepository _transactionRepository;
  final GetCategoriesUseCase _getCategories;

  @override
  String get quickEntryCategoryType => CategoryType.income;

  @override
  final Rx<CategoryEntity?> selectedCategory = Rx<CategoryEntity?>(null);

  @override
  final RxList<UnifiedCategoryItem> unifiedItems = <UnifiedCategoryItem>[].obs;
  final RxBool hasLoadingUnified = false.obs;

  @override
  final ScrollController categoryScrollController = ScrollController();

  @override
  final RxInt categoryKey = 0.obs;

  final RxList<CategoryEntity> _cachedCategories = <CategoryEntity>[].obs;
  final RxBool hasLoadingCategories = false.obs;

  /// Set right before [categoryKey] is bumped by
  /// [TransactionFormController.applyQuickEntryCategory], so the remounted
  /// `CategorySelectionSection` resolves and reports back the real
  /// [CategoryEntity] for this id.
  @override
  final Rx<String?> pendingPrefillCategoryId = Rx<String?>(null);

  final RxList<int> quickAmounts = RxList<int>(MoneyConstants.quickAmounts);

  @override
  void onInit() {
    super.onInit();
    _loadAll();
    quickEntry.initQuickEntry();
    ever(CurrencyConstants.onCurrencyChanged, (_) => loadSuggestions());

    ever(
      CategorySettingsController.onCategoriesChanged,
      (_) => _rebuildUnifiedItems(),
    );

    // Auto-scroll when selection changes
    ever(selectedCategory, (_) => scrollToSelected());
  }

  Future<void> _loadAll() async {
    hasLoadingCategories.value = true;
    hasLoadingUnified.value = true;

    try {
      await _loadCategories();
      await loadSuggestions();
      await _loadRecentIncomes();
      await _rebuildUnifiedItems();
    } catch (_) {
    } finally {
      hasLoadingCategories.value = false;
      hasLoadingUnified.value = false;
    }

    if (hasEditing && editingTransaction != null) {
      _resolveCategoryForEdit(editingTransaction!);
    } else if (unifiedItems.isNotEmpty &&
        selectedCategory.value == null &&
        !hasEditing &&
        quickEntry.quickEntryController.text.isEmpty) {
      final first = unifiedItems.first;
      final cat = getCachedCategoryById(first.categoryId);
      if (cat != null) setCategory(cat);
    }
  }

  @override
  void loadForEdit(TransactionEntity transaction) {
    super.loadForEdit(transaction);
    _resolveCategoryForEdit(transaction);
  }

  void _resolveCategoryForEdit(TransactionEntity transaction) {
    if (transaction.categoryId.isNotEmpty) {
      final category = getCachedCategoryById(transaction.categoryId);
      if (category != null) {
        setCategory(category);
        return;
      }
    }
    clearCategorySelection();
  }

  Future<void> _loadRecentIncomes() async {
    final result = await _transactionRepository.getTransactions(
      const CcPaginationRequest(page: 1, itemsPerPage: 100),
      type: TransactionType.income,
    );
    result.when((transactions) {
      recentIncomes = transactions;
    }, (_) {});
  }

  List<TransactionEntity> recentIncomes = [];
  @override
  void applySuggestedCategory(String categoryId) {
    final category = getCachedCategoryById(categoryId);
    if (category != null && category.hasEnabled) {
      setCategory(category);
    } else {
      clearCategorySelection();
    }
  }

  Future<void> _rebuildUnifiedItems() async {
    // Track selected category before rebuild to preserve scroll position
    final selectedId = selectedCategory.value?.id;

    final result = await _getCategories();
    final allCats = result.tryGetSuccess() ?? [];
    final incomeCats = allCats
        .where((c) => c.type == CategoryType.income && c.hasEnabled)
        .toList();

    // Check if selected category still exists and is enabled
    final selectedCategoryStillExists = incomeCats.any(
      (c) => c.id == selectedId,
    );
    if (!selectedCategoryStillExists && selectedId != null) {
      // Clear selection if category no longer exists or is disabled
      selectedCategory.value = null;
    }

    // Clear old keys that are no longer in the new list
    final newIds = incomeCats.map((c) => 'cat_${c.id}').toSet();
    pruneItemKeys(newIds);

    final settings = await saver.profileSettings();
    final items = IncomeCategoryItems.build(
      incomeCats: incomeCats,
      recentIncomes: recentIncomes,
      lastRecordedCatTime: lastRecordedCatTime,
      birthYear: settings.birthYear,
    );
    unifiedItems.assignAll(items);

    scrollAfterRebuild(
      selectedStillExists: selectedCategoryStillExists && selectedId != null,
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
    categoryScrollController.dispose();
    quickEntry.disposeQuickEntry();
    super.onClose();
  }

  @override
  void onTabActivated() {
    loadSuggestions();
    refreshMonthlySuggestion();
  }

  Future<void> loadSuggestions() async {
    final settings = await saver.profileSettings();
    currencyCode.value = settings.currencyCode;
    final suggestions = MoneyConstants.getIncomeSuggestions(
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
  void applyResolvedCategory(CategoryEntity category) {
    final hasCategorySame = selectedCategory.value?.id == category.id;
    selectedCategory.value = category;
    if (hasCategorySame) {
      scrollToSelected();
    }
  }

  @override
  Future<void> onReset() async {
    selectedCategory.value = null;
    billMatchSuggestion.value = null;
    categoryKey.value++;
    quickEntry.resetQuickEntry();
    await _rebuildUnifiedItems();
  }

  @override
  void clearCategorySelection() {
    selectedCategory.value = null;
  }

  void setCategory(CategoryEntity category) {
    final hasCategorySame = selectedCategory.value?.id == category.id;
    selectedCategory.value = category;
    // Manual selection clears any pending prefill from AI suggestions so it
    // doesn't clobber the user's choice on the next rebuild.
    pendingPrefillCategoryId.value = null;
    if (hasCategorySame) {
      scrollToSelected();
    }
  }
}
