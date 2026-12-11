import 'dart:async';

import 'package:cc_sdk/export_cc_sdk.dart' hide getIt;
import 'package:cc_sdk_data/export_cc_sdk_data.dart';
import 'package:cc_sdk_ui/export_cc_sdk_ui.dart';
import 'package:domain_features/core/contracts/guideline_provider.dart';
import 'package:domain_features/core/contracts/user_level_provider.dart';
import 'package:domain_features/core/domain/entities/transaction_entity.dart';
import 'package:domain_features/features/budget_limit/export_budget_limit.dart';
import 'package:domain_features/features/category/export_category.dart';
import 'package:domain_features/features/firestore/guest_login_prompt_service.dart';
import 'package:easy_localization/easy_localization.dart' as el;
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:injectable/injectable.dart';
import 'package:message/export_message.dart';

import '../../../../core/budget/budget_name_helper.dart';
import '../../../../core/constant/currency_constants.dart';
import '../../../../core/constant/money_constants.dart';
import '../../../../core/currency/money_formatter.dart';
import '../../../../core/di/di.dart';
import '../../../../core/presentation/helper/budget_over_limit_helper.dart';
import '../../../../core/suggestion/location_suggestion_helper.dart';
import '../../../../core/suggestion/merchant_matcher.dart';
import '../../../../core/suggestion/time_based_suggestion_helper.dart';
import '../../../category/data/datasources/local/category_age_order.dart';
import '../../../notification/domain/usecases/check_budget_threshold_usecase.dart';
import '../../../profile/domain/usecases/get_profile_settings_usecase.dart';
import '../../domain/repositories/transaction_repository.dart';
import '../../domain/usecases/create_transaction_usecase.dart';
import '../../domain/usecases/get_monthly_recurring_match_usecase.dart';
import '../../domain/usecases/update_transaction_usecase.dart';
import '../models/unified_category_item.dart';
import '../widgets/base/category_selection_layout.dart';
import 'quick_entry_batch_session.dart';
import 'quick_entry_handler.dart';
import 'quick_entry_session.dart';
import 'smart_suggestion_source.dart';
import 'suggestion_prefill_mixin.dart';
import 'transaction_form_controller.dart';

const String _debugTag = 'ExpenseFormCategoryScroll';

@injectable
class ExpenseFormController extends TransactionFormController
    with SuggestionPrefillMixin, WidgetsBindingObserver
    implements SmartSuggestionSource {
  ExpenseFormController(
    this._transactionRepository,
    this._getCategories,
    this._guidelineProvider,
    this.quickEntryHandler,
  );

  final QuickEntryHandler quickEntryHandler;

  @override
  late final QuickEntrySession quickEntry = QuickEntryBatchSession(
    this,
    quickEntryHandler,
  );

  final GuidelineProvider _guidelineProvider;

  final TransactionRepository _transactionRepository;
  final GetCategoriesUseCase _getCategories;

  // Use getIt for additional dependencies to avoid DI module mismatches
  // until a full build_runner run is completed.
  GetBudgetLimitStatsUseCase get _getBudgetStats =>
      getIt<GetBudgetLimitStatsUseCase>();

  @override
  String get quickEntryCategoryType => CategoryType.expense;

  final Rx<CategoryEntity?> selectedCategory = Rx<CategoryEntity?>(null);
  final Rx<BudgetLimitEntity?> selectedBudget = Rx<BudgetLimitEntity?>(null);

  final RxList<UnifiedCategoryItem> unifiedItems = <UnifiedCategoryItem>[].obs;
  final RxBool hasLoadingUnified = false.obs;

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
    super.onTabDeactivated();
    hideSuggestionsWhileInactive();
  }

  Future<void> loadSuggestions() async {
    final settings = await getIt<GetProfileSettingsUseCase>().call();
    currencyCode.value = settings.currencyCode;
    final suggestions = MoneyConstants.getExpenseSuggestions(
      settings.birthYear,
      currencyCode: currencyCode.value,
    );
    quickAmounts.assignAll(suggestions);
  }

  final Map<String, GlobalKey> _itemKeys = {};

  GlobalKey getItemKey(int index) {
    if (index < 0 || index >= unifiedItems.length) {
      return GlobalKey(debugLabel: 'expense_item_invalid');
    }
    final itemId = unifiedItems[index].id;
    return _itemKeys.putIfAbsent(
      'expense_$itemId',
      () => GlobalKey(debugLabel: 'expense_item_$itemId'),
    );
  }

  String? timeBasedSuggestedCategoryId;

  final Rx<TransactionEntity?> merchantMatchSuggestion = Rx<TransactionEntity?>(
    null,
  );

  final Rx<TransactionEntity?> locationMatchSuggestion = Rx<TransactionEntity?>(
    null,
  );

  final Rx<TransactionEntity?> billMatchSuggestion = Rx<TransactionEntity?>(
    null,
  );

  double? _currentLat;
  double? _currentLng;

  TransactionEntity? _lastLocationMatch;
  TransactionEntity? _lastBillMatch;
  bool _locationSuggestionLoaded = false;
  String? _dismissedLocationMatchId;

  List<TransactionEntity> _recentExpenses = [];
  MerchantMatcher _merchantMatcher = MerchantMatcher(const []);
  Timer? _merchantMatchDebounce;
  final Map<String, DateTime> _lastRecordedCatTime = {};
  final Map<String, DateTime> _lastRecordedBudgetTime = {};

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

    noteController.addListener(_onNoteChanged);
    quickEntry.initQuickEntry();
    // Location suggestions refresh when the app resumes.
    WidgetsBinding.instance.addObserver(this);
    ever(CurrencyConstants.onCurrencyChanged, (_) => loadSuggestions());

    // Handle AI category suggestions by resolving to a budget or category
    ever(pendingPrefillCategoryId, (String? categoryId) {
      if (categoryId != null && categoryId.isNotEmpty) {
        // 1. Try to find a budget for this category first (highest priority)
        final budgetMatch = unifiedItems.firstWhereOrNull(
          (item) => item.hasBudget && item.categoryId == categoryId,
        );
        if (budgetMatch != null) {
          final budget = _findBudgetById(budgetMatch.budgetId!);
          if (budget != null) {
            setBudget(budget);
            return;
          }
        }

        // 2. Fallback: Select the base category if no budget exists
        final cat = getCachedCategoryById(categoryId);
        if (cat != null) {
          setCategory(cat);
          return;
        }
      }
    });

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
    everAll([selectedCategory, selectedBudget], (_) => _scrollToSelected());
  }

  /// Index of the card that represents the current selection, or -1.
  ///
  /// A category that owns a budget is represented in [unifiedItems] by its
  /// budget card alone, so the lookup has to fall back to a category-id match
  /// instead of requiring a non-budget item.
  int _selectedItemIndex() {
    final budget = selectedBudget.value;
    final category = selectedCategory.value;

    if (budget != null) {
      final byBudget = unifiedItems.indexWhere(
        (item) => item.hasBudget && item.budgetId == budget.id,
      );
      if (byBudget != -1) return byBudget;
    }
    if (category != null) {
      return unifiedItems.indexWhere((item) => item.categoryId == category.id);
    }
    return -1;
  }

  int? _pendingScrollIndex;

  void _scrollToSelected() {
    if (unifiedItems.isEmpty) return;
    if (!categoryScrollController.hasClients) return;

    final index = _selectedItemIndex();
    if (index == -1) return;

    _pendingScrollIndex = index;

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_pendingScrollIndex == index) {
        // Brings the selected card into view by scrolling the category grid
        // to that card's column.
        revealCategoryGridItem(
          scrollController: categoryScrollController,
          index: index,
          itemCount: unifiedItems.length,
        );
      }
    });
  }

  BudgetLimitEntity? _findBudgetById(String id) {
    return budgets.firstWhereOrNull((b) => b.budget.id == id)?.budget;
  }

  List<BudgetLimitStatsEntity> get budgets {
    if (Get.isRegistered<BudgetLimitController>()) {
      return Get.find<BudgetLimitController>().budgets;
    }
    return [];
  }

  Future<void> _loadAll() async {
    hasLoadingCategories.value = true;
    hasLoadingUnified.value = true;

    try {
      await _loadCategories();
      await loadSuggestions();
      await _loadRecentExpenses();
      await _rebuildUnifiedItems();
    } catch (_) {
    } finally {
      hasLoadingCategories.value = false;
      hasLoadingUnified.value = false;
    }

    refreshTimeBasedSuggestion();

    if (hasEditing && editingTransaction != null) {
      _resolveCategoryForEdit(editingTransaction!);
    } else if (unifiedItems.isNotEmpty &&
        selectedBudget.value == null &&
        selectedCategory.value == null &&
        !hasEditing &&
        quickEntry.quickEntryController.text.isEmpty) {
      final first = unifiedItems.first;
      if (first.hasBudget) {
        final budget = _findBudgetById(first.budgetId!);
        if (budget != null) setBudget(budget);
      } else {
        final cat = getCachedCategoryById(first.categoryId);
        if (cat != null) setCategory(cat);
      }
    }
  }

  @override
  void loadForEdit(TransactionEntity transaction) {
    super.loadForEdit(transaction);
    _resolveCategoryForEdit(transaction);
  }

  void _resolveCategoryForEdit(TransactionEntity transaction) {
    if (transaction.budgetId != null && transaction.budgetId!.isNotEmpty) {
      final budget = _findBudgetById(transaction.budgetId!);
      if (budget != null) {
        setBudget(budget);
        return;
      }
    }

    if (transaction.categoryId.isNotEmpty) {
      final category = getCachedCategoryById(transaction.categoryId);
      if (category != null) {
        setCategory(category);
        return;
      }
    }

    clearCategorySelection();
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
    _itemKeys.removeWhere((id, key) => !newIds.contains(id));

    // Map of CategoryID -> Last used Date
    // Map of BudgetID -> Last used Date
    final lastUsedCat = <String, DateTime>{};
    final lastUsedBudget = <String, DateTime>{};

    for (final tx in _recentExpenses) {
      final txTime = DateTime.fromMicrosecondsSinceEpoch(
        int.tryParse(tx.id.split('_').first) ?? tx.date.microsecondsSinceEpoch,
      );
      if (tx.categoryId.isNotEmpty) {
        final current = lastUsedCat[tx.categoryId];
        if (current == null || txTime.isAfter(current)) {
          lastUsedCat[tx.categoryId] = txTime;
        }
      }
      if (tx.budgetId != null && tx.budgetId!.isNotEmpty) {
        final current = lastUsedBudget[tx.budgetId!];
        if (current == null || txTime.isAfter(current)) {
          lastUsedBudget[tx.budgetId!] = txTime;
        }
      }
    }

    _lastRecordedCatTime.forEach((catId, time) {
      final current = lastUsedCat[catId];
      if (current == null || time.isAfter(current)) {
        lastUsedCat[catId] = time;
      }
    });
    _lastRecordedBudgetTime.forEach((budgetId, time) {
      final current = lastUsedBudget[budgetId];
      if (current == null || time.isAfter(current)) {
        lastUsedBudget[budgetId] = time;
      }
    });

    final items = <UnifiedCategoryItem>[];
    final budgetCategoryIds = <String>{};

    // Tie-breaking order when lastActivityAt is the same (i.e. no history yet):
    // the life-stage order for the user's birth year, so a first-time user sees
    // the categories people of their age actually record first. Categories not
    // in that list (e.g. custom ones) follow in seed order.
    final settings = await getIt<GetProfileSettingsUseCase>().call();
    final ageOrder = CategoryAgeOrder.expenseOrder(settings.birthYear);
    final seedIndexMap = <String, int>{};
    for (int i = 0; i < expenseCats.length; i++) {
      final ageIndex = ageOrder.indexOf(expenseCats[i].nameKey);
      seedIndexMap[expenseCats[i].id] = ageIndex >= 0
          ? ageIndex
          : ageOrder.length + i;
    }

    // Add Budgets (deduplicated by categoryId so each category appears at most ONCE)
    for (final b in currentBudgets) {
      if (budgetCategoryIds.contains(b.budget.categoryId)) {
        continue; // Skip duplicate budget limits for the same category
      }
      budgetCategoryIds.add(b.budget.categoryId);
      // Use DateTime(2000) as fallback if no activity, since Entity lacks updatedAt
      final lastActivity = lastUsedBudget[b.budget.id] ?? DateTime(2000);

      String? nameKey;
      String? customName;
      final category = expenseCats.firstWhereOrNull(
        (c) => c.id == b.budget.categoryId,
      );

      // If the budget name matches the default for its category in any
      // supported language, and the user hasn't customized it, we mark it
      // for translation in the UI.
      if (category != null &&
          BudgetNameHelper.hasDefaultName(
            b.budget.name,
            key: category.nameKey,
          )) {
        nameKey = category.nameKey;
      } else {
        customName = b.budget.name;
      }

      items.add(
        UnifiedCategoryItem(
          id: 'budget_${b.budget.id}',
          budgetId: b.budget.id,
          categoryId: b.budget.categoryId,
          nameKey: nameKey,
          customName: customName,
          categoryNameKey: category?.nameKey,
          iconCode: b.iconCode,
          iconFamily: b.iconFamily,
          lastActivityAt: lastActivity,
          hasBudget: true,
          initialOrder: seedIndexMap[b.budget.categoryId] ?? 999,
        ),
      );
    }

    // Add Categories (only if they don't have a specific budget)
    for (final c in expenseCats) {
      if (budgetCategoryIds.contains(c.id)) continue;

      final lastActivity = lastUsedCat[c.id] ?? DateTime(2000);
      items.add(
        UnifiedCategoryItem(
          id: 'cat_${c.id}',
          categoryId: c.id,
          nameKey: c.nameKey,
          iconCode: c.iconCode,
          iconFamily: c.iconFamily,
          lastActivityAt: lastActivity,
          hasBudget: false,
          initialOrder: seedIndexMap[c.id] ?? 999,
        ),
      );
    }

    // Sort strategy:
    // 1. Primary: Most recently used (lastActivityAt descending)
    // 2. Secondary: life-stage order (initialOrder ascending) for a stable first launch
    items.sort((a, b) {
      final activityCompare = b.lastActivityAt.compareTo(a.lastActivityAt);
      if (activityCompare != 0) return activityCompare;
      return a.initialOrder.compareTo(b.initialOrder);
    });

    unifiedItems.assignAll(items);

    // A rebuild can drop the resolved budget (e.g. the shared
    // BudgetLimitController had not loaded its list yet) while keeping the
    // selected category. Since the unified list represents a category that has
    // a budget with the budget item only, losing the budget leaves the selected
    // category with no visible card. Re-resolve it from the freshly built list.
    final currentCategory = selectedCategory.value;
    if (currentCategory != null && selectedBudget.value == null) {
      final budgetMatch = items.firstWhereOrNull(
        (i) => i.hasBudget && i.categoryId == currentCategory.id,
      );
      if (budgetMatch != null) {
        selectedBudget.value = _findBudgetById(budgetMatch.budgetId!);
      }
    }
    // Scroll to selected item after rebuild if it still exists
    final selectedStillExists =
        selectedBudgetStillExists || selectedCategoryStillExists;
    if (selectedStillExists) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _scrollToSelected();
      });
    } else if (!selectedStillExists) {
      // Reset scroll to start if selected item no longer exists
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (categoryScrollController.hasClients &&
            categoryScrollController.positions.isNotEmpty) {
          categoryScrollController.animateTo(
            0,
            duration: const Duration(milliseconds: 300),
            curve: Curves.easeOutCubic,
          );
        }
      });
    }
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
    _merchantMatchDebounce?.cancel();
    noteController.removeListener(_onNoteChanged);
    categoryScrollController.dispose();
    WidgetsBinding.instance.removeObserver(this);
    quickEntry.disposeQuickEntry();
    super.onClose();
  }

  @override
  void applyResolvedCategory(CategoryEntity category) {
    // Determine budget match first before updating Rx values so _scrollToSelected evaluates correctly
    final budgetMatch = unifiedItems.firstWhereOrNull(
      (item) => item.hasBudget && item.categoryId == category.id,
    );
    final targetBudget = budgetMatch != null
        ? _findBudgetById(budgetMatch.budgetId!)
        : null;
    final hasCategorySame = selectedCategory.value?.id == category.id;
    final hasBudgetSame = selectedBudget.value?.id == targetBudget?.id;

    selectedBudget.value = targetBudget;
    selectedCategory.value = category;

    // If both values were already identical, everAll will not fire; ensure card visibility
    if (hasCategorySame && hasBudgetSame) {
      _scrollToSelected();
    }
  }

  @override
  Future<void> onReset() async {
    selectedCategory.value = null;
    selectedBudget.value = null;
    merchantMatchSuggestion.value = null;
    locationMatchSuggestion.value = null;
    billMatchSuggestion.value = null;
    _lastLocationMatch = null;
    _lastBillMatch = null;
    _dismissedLocationMatchId = null;
    quickEntry.resetQuickEntry();
    refreshTimeBasedSuggestion();
    categoryKey.value++;
    await _rebuildUnifiedItems();
  }

  @override
  void clearCategorySelection() {
    selectedCategory.value = null;
    selectedBudget.value = null;
  }

  void setCategory(CategoryEntity category) {
    final hasCategorySame = selectedCategory.value?.id == category.id;
    selectedCategory.value = category;
    selectedBudget.value = null;

    // Prefer the most recently used budget for this category if multiple exist
    final budgetMatch = unifiedItems.firstWhereOrNull(
      (item) => item.hasBudget && item.categoryId == category.id,
    );
    if (budgetMatch != null) {
      selectedBudget.value = _findBudgetById(budgetMatch.budgetId!);
    }

    pendingPrefillCategoryId.value = null;
    if (hasCategorySame && selectedBudget.value == null) {
      _scrollToSelected();
    }
  }

  void setBudget(BudgetLimitEntity budget) {
    final hasBudgetSame = selectedBudget.value?.id == budget.id;
    selectedBudget.value = budget;
    // When a budget is picked, its category is automatically selected
    final category = getCachedCategoryById(budget.categoryId);
    if (category != null) {
      selectedCategory.value = category;
    }
    pendingPrefillCategoryId.value = null;
    categoryKey.value++;
    if (hasBudgetSame) {
      _scrollToSelected();
    }
  }

  void refreshTimeBasedSuggestion() {
    timeBasedSuggestedCategoryId = suggestExpenseCategoryIdForHour(
      DateTime.now().hour,
    );
  }

  Future<void> _loadRecentExpenses() async {
    final result = await _transactionRepository.getTransactions(
      const CcPaginationRequest(page: 1, itemsPerPage: 100),
      type: TransactionType.expense,
    );
    result.when((transactions) {
      _recentExpenses = transactions;
      _merchantMatcher = MerchantMatcher(transactions);
    }, (_) {});
  }

  void _onNoteChanged() {
    _merchantMatchDebounce?.cancel();
    _merchantMatchDebounce = Timer(
      const Duration(milliseconds: 400),
      _runMerchantMatch,
    );
  }

  void _runMerchantMatch() {
    if (!getIt<UserLevelProvider>().status.canUseAiSmartEntry) {
      return;
    }
    merchantMatchSuggestion.value = _merchantMatcher.findBest(
      noteController.text,
    );
    _publishFallbackSuggestions();
  }

  void dismissMerchantMatch() {
    merchantMatchSuggestion.value = null;
    _publishFallbackSuggestions();
  }

  /// Pre-fills category/amount/wallet from the fuzzy-matched past expense —
  /// same "prefill, user still confirms" contract as [applyTemplate].
  Future<void> applyMerchantMatch(TransactionEntity match) async {
    await prefillFromTransaction(match);
    merchantMatchSuggestion.value = null;
    locationMatchSuggestion.value = null;
    billMatchSuggestion.value = null;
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
      _refreshLocationSuggestionIfMoved();
    }
  }

  Future<void> refreshLocationSuggestion() async {
    if (_locationSuggestionLoaded) return;
    _locationSuggestionLoaded = true;

    locationMatchSuggestion.value = null;
    _lastLocationMatch = null;
    _currentLat = null;
    _currentLng = null;
    billMatchSuggestion.value = null;
    _lastBillMatch = null;
    final billLoad = _loadMonthlyBillSuggestion();
    await _loadRecentExpenses();
    await _loadLocationSuggestion();
    await billLoad;
  }

  Future<void> _refreshLocationSuggestionIfMoved() async {
    if (!_locationSuggestionLoaded) return;
    if (!getIt<UserLevelProvider>().status.canUseAiSmartEntry) return;

    final position = await getIt<CcLocationService>().getCurrentPosition();
    if (position == null) return;

    final hasMoved =
        _currentLat == null ||
        _currentLng == null ||
        CcGeoPosition.distanceBetweenMeters(
              _currentLat!,
              _currentLng!,
              position.latitude,
              position.longitude,
            ) >
            locationMatchRadiusMeters;
    if (!hasMoved) return;

    _applyLocationFix(position.latitude, position.longitude);
  }

  Future<void> _loadLocationSuggestion() async {
    if (!getIt<UserLevelProvider>().status.canUseAiSmartEntry) {
      return;
    }

    final lastKnown = await getIt<CcLocationService>().getLastKnownPosition();
    if (lastKnown != null) {
      _applyLocationFix(lastKnown.latitude, lastKnown.longitude);
    }

    // Fire the real GPS lock in the background so the cached fix above (if
    // any) isn't held up waiting for it.
    unawaited(_refreshWithCurrentPosition());
  }

  Future<void> _refreshWithCurrentPosition() async {
    final position = await getIt<CcLocationService>().getCurrentPosition();
    if (position != null) {
      _applyLocationFix(position.latitude, position.longitude);
    }
  }

  void _applyLocationFix(double lat, double lng) {
    _currentLat = lat;
    _currentLng = lng;

    final candidates = _recentExpenses
        .where((t) => t.lat != null && t.lng != null)
        .toList();

    _lastLocationMatch = findNearbyExpenseMatch(
      lat: lat,
      lng: lng,
      candidates: candidates,
    );
    _publishFallbackSuggestions();
  }

  Future<void> _loadMonthlyBillSuggestion() async {
    if (!getIt<UserLevelProvider>().status.canUseAiSmartEntry) {
      return;
    }

    final result = await getIt<GetMonthlyRecurringMatchUseCase>().call(
      type: TransactionType.expense,
    );
    _lastBillMatch = result.tryGetSuccess();
    _publishFallbackSuggestions();
  }

  void _publishFallbackSuggestions() {
    if (merchantMatchSuggestion.value == null) {
      locationMatchSuggestion.value =
          _lastLocationMatch?.id == _dismissedLocationMatchId
          ? null
          : _lastLocationMatch;
      billMatchSuggestion.value = _lastBillMatch;
    }
  }

  void hideSuggestionsWhileInactive() {
    merchantMatchSuggestion.value = null;
    locationMatchSuggestion.value = null;
    billMatchSuggestion.value = null;
  }

  void restoreActiveTabSuggestions() {
    _publishFallbackSuggestions();
  }

  void dismissLocationMatch() {
    _dismissedLocationMatchId = locationMatchSuggestion.value?.id;
    locationMatchSuggestion.value = null;
  }

  void dismissBillMatch() {
    billMatchSuggestion.value = null;
  }

  @override
  SmartSuggestion? get activeSuggestion {
    final merchantMatch = merchantMatchSuggestion.value;
    final billMatch = billMatchSuggestion.value;
    final locationMatch = locationMatchSuggestion.value;

    if (merchantMatch != null) {
      return SmartSuggestion(
        match: merchantMatch,
        icon: Icons.auto_awesome,
        hintKey: PrjLocaleKeys.transaction_merchant_match_hint,
      );
    }
    if (billMatch != null) {
      return SmartSuggestion(
        match: billMatch,
        icon: Icons.event_repeat,
        hintKey: PrjLocaleKeys.transaction_bill_match_hint,
      );
    }
    if (locationMatch != null) {
      return SmartSuggestion(
        match: locationMatch,
        icon: Icons.place,
        hintKey: PrjLocaleKeys.transaction_location_match_hint,
      );
    }
    return null;
  }

  @override
  String get suggestionCurrencyCode => currencyCode.value;

  @override
  Future<void> applyActiveSuggestion() async {
    final merchantMatch = merchantMatchSuggestion.value;
    if (merchantMatch != null) {
      await applyMerchantMatch(merchantMatch);
      return;
    }
    final billMatch = billMatchSuggestion.value;
    if (billMatch != null) {
      await applyBillMatch(billMatch);
      return;
    }
    final locationMatch = locationMatchSuggestion.value;
    if (locationMatch != null) await applyLocationMatch(locationMatch);
  }

  @override
  void dismissActiveSuggestion() {
    if (merchantMatchSuggestion.value != null) {
      dismissMerchantMatch();
    } else if (billMatchSuggestion.value != null) {
      dismissBillMatch();
    } else {
      dismissLocationMatch();
    }
  }

  Future<void> applyLocationMatch(TransactionEntity match) async {
    await prefillFromTransaction(match);
    locationMatchSuggestion.value = null;
    _lastLocationMatch = null;
    _dismissedLocationMatchId = null;
  }

  Future<void> applyBillMatch(TransactionEntity match) async {
    await prefillFromTransaction(match);
    billMatchSuggestion.value = null;
    _lastBillMatch = null;
  }

  @override
  Future<void> submitForm(BuildContext context) async {
    if (hasSubmitting.value || !canSubmit) return;
    hasSubmitting.value = true;

    final categoryId = selectedCategory.value?.id ?? '';
    final categoryLabel = selectedBudget.value != null
        ? selectedBudget.value!.name
        : selectedCategory.value != null
        ? el.tr(selectedCategory.value!.nameKey)
        : '';
    final amount = int.tryParse(amountStr.value) ?? 0;

    final lastCategory = selectedCategory.value;
    final lastBudget = selectedBudget.value;
    final now = DateTime.now();
    if (categoryId.isNotEmpty) _lastRecordedCatTime[categoryId] = now;
    if (selectedBudget.value?.id != null) {
      _lastRecordedBudgetTime[selectedBudget.value!.id] = now;
    }

    final result = hasEditing
        ? await getIt<UpdateTransactionUseCase>().call(
            UpdateTransactionParams(
              original: editingTransaction!,
              amount: amount,
              categoryId: categoryId,
              categoryLabel: categoryLabel,
              categoryIconCode: selectedCategory.value?.iconCode,
              categoryIconFamily: selectedCategory.value?.iconFamily,
              budgetId: selectedBudget.value?.id,
              walletId: selectedWalletId.value ?? '',
              note: composeNote(),
              date: date.value,
            ),
          )
        : await getIt<CreateTransactionUseCase>().call(
            CreateTransactionParams(
              type: TransactionType.expense,
              amount: amount,
              categoryId: categoryId,
              categoryLabel: categoryLabel,
              categoryIconCode: selectedCategory.value?.iconCode,
              categoryIconFamily: selectedCategory.value?.iconFamily,
              budgetId: selectedBudget.value?.id,
              walletId: selectedWalletId.value ?? '',
              note: composeNote(),
              date: date.value,
              lat: _currentLat,
              lng: _currentLng,
            ),
          );
    hasSubmitting.value = false;

    result.when(
      (_) async {
        final settings = await getIt<GetProfileSettingsUseCase>().call();
        final savedAmount = MoneyFormatter.formatWithSymbol(
          amount,
          currencyCode: settings.currencyCode,
        );

        BudgetOverLimitEntity? overLimit;
        if (categoryId.isNotEmpty) {
          final overResult = await getIt<GetBudgetOverLimitCountUseCase>().call(
            categoryId,
          );
          overLimit = overResult.tryGetSuccess();
        }

        if (categoryId.isNotEmpty && !hasEditing) {
          getIt<CheckBudgetThresholdUseCase>().call(
            categoryId: categoryId,
            transactionAmount: amount,
          );
        }
        if (!context.mounted) return;

        if (overLimit != null) {
          CcSnackBarHelper.showSnackBar(
            context: context,
            message: el.tr(
              PrjLocaleKeys.budget_over_limit_count,
              namedArgs: {
                'name': overLimit.budgetName,
                'count': '${overLimit.count}',
              },
            ),
            textColor: budgetOverLimitColor(overLimit.count, context),
          );
        } else {
          CcSnackBarHelper.showSuccessSnackBar(
            context: context,
            message: el.tr(
              hasEditing
                  ? PrjLocaleKeys.transaction_expense_updated
                  : PrjLocaleKeys.transaction_expense_saved,
              namedArgs: {'amount': savedAmount},
            ),
          );
        }
        if (hasEditing) {
          onEditSaved?.call();
        } else {
          await resetForm();
          if (lastBudget != null) {
            setBudget(lastBudget);
          } else if (lastCategory != null) {
            setCategory(lastCategory);
          }
          // Reset scroll to start since the selected item is now at index 0
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (categoryScrollController.hasClients &&
                categoryScrollController.positions.isNotEmpty) {
              categoryScrollController.jumpTo(0);
            }
          });
        }
        await refreshParent();
        // Guideline: first_transaction completed
        _guidelineProvider.completeTask('first_transaction');
        if (!hasEditing && context.mounted) {
          unawaited(getIt<GuestLoginPromptService>().maybeShow(context));
        }
      },
      (error) => CcSnackBarHelper.showErrorSnackBar(
        context: context,
        message: el.tr(error.message),
      ),
    );
  }
}
