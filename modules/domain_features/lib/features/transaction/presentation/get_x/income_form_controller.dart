import 'dart:async';

import 'package:cc_sdk_data/export_cc_sdk_data.dart';
import 'package:cc_sdk_ui/export_cc_sdk_ui.dart';
import 'package:domain_features/core/contracts/user_level_provider.dart';
import 'package:domain_features/core/domain/entities/transaction_entity.dart';
import 'package:domain_features/features/category/export_category.dart';
import 'package:domain_features/features/firestore/guest_login_prompt_service.dart';
import 'package:easy_localization/easy_localization.dart' as el;
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:injectable/injectable.dart';
import 'package:message/export_message.dart';

import '../../../../core/constant/currency_constants.dart';
import '../../../../core/constant/money_constants.dart';
import '../../../../core/currency/money_formatter.dart';
import '../../../../core/di/di.dart';
import '../../../category/data/datasources/local/category_age_order.dart';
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

part 'income_category_actions.dart';
part 'income_form_submission.dart';
part 'income_suggestion_loading.dart';

const String _debugTag = 'IncomeCategoryScroll';

@injectable
class IncomeFormController extends TransactionFormController
    with SuggestionPrefillMixin
    implements SmartSuggestionSource {
  IncomeFormController(
    this._transactionRepository,
    this._getCategories,
    this.quickEntryHandler,
  );

  final QuickEntryHandler quickEntryHandler;

  @override
  late final QuickEntrySession quickEntry = QuickEntryBatchSession(
    this,
    quickEntryHandler,
  );

  @override
  void clearFeatureStateForAccount() {
    selectedCategory.value = null;
    unifiedItems.clear();
    _cachedCategories.clear();
    pendingPrefillCategoryId.value = null;
    billMatchSuggestion.value = null;
    _recentIncomes = [];
    _lastRecordedCatTime.clear();
    _monthlySuggestionLoaded = false;
  }

  final TransactionRepository _transactionRepository;
  final GetCategoriesUseCase _getCategories;

  @override
  String get quickEntryCategoryType => CategoryType.income;

  final Rx<CategoryEntity?> selectedCategory = Rx<CategoryEntity?>(null);

  final RxList<UnifiedCategoryItem> unifiedItems = <UnifiedCategoryItem>[].obs;
  final RxBool hasLoadingUnified = false.obs;

  final ScrollController categoryScrollController = ScrollController();

  @override
  final RxInt categoryKey = 0.obs;

  final Map<String, GlobalKey> _itemKeys = {};

  GlobalKey getItemKey(int index) {
    if (index < 0 || index >= unifiedItems.length) {
      return GlobalKey(debugLabel: 'income_item_invalid');
    }
    final itemId = unifiedItems[index].id;
    return _itemKeys.putIfAbsent(
      'income_$itemId',
      () => GlobalKey(debugLabel: 'income_item_$itemId'),
    );
  }

  final RxList<CategoryEntity> _cachedCategories = <CategoryEntity>[].obs;
  final RxBool hasLoadingCategories = false.obs;

  /// Set right before [categoryKey] is bumped by
  /// [TransactionFormController.applyQuickEntryCategory], so the remounted
  /// `CategorySelectionSection` resolves and reports back the real
  /// [CategoryEntity] for this id.
  @override
  final Rx<String?> pendingPrefillCategoryId = Rx<String?>(null);

  final RxList<int> quickAmounts = RxList<int>(MoneyConstants.quickAmounts);

  final Rx<TransactionEntity?> billMatchSuggestion = Rx<TransactionEntity?>(
    null,
  );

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
    ever(selectedCategory, (_) => _scrollToSelected());
  }

  @override
  void loadForEdit(TransactionEntity transaction) {
    super.loadForEdit(transaction);
    _resolveCategoryForEdit(transaction);
  }

  List<TransactionEntity> _recentIncomes = [];
  final Map<String, DateTime> _lastRecordedCatTime = {};

  bool _monthlySuggestionLoaded = false;

  Future<void> refreshMonthlySuggestion() async {
    if (_monthlySuggestionLoaded) return;
    if (!getIt<UserLevelProvider>().status.canUseAiSmartEntry) return;
    _monthlySuggestionLoaded = true;

    final result = await getIt<GetMonthlyRecurringMatchUseCase>().call(
      type: TransactionType.income,
    );
    billMatchSuggestion.value = result.tryGetSuccess();
  }

  Future<void> applyBillMatch(TransactionEntity match) async {
    await prefillFromTransaction(match);
    billMatchSuggestion.value = null;
  }

  @override
  void applySuggestedCategory(String categoryId) {
    final category = getCachedCategoryById(categoryId);
    if (category != null && category.hasEnabled) {
      setCategory(category);
    } else {
      clearCategorySelection();
    }
  }

  void dismissBillMatch() {
    billMatchSuggestion.value = null;
  }

  @override
  SmartSuggestion? get activeSuggestion {
    final billMatch = billMatchSuggestion.value;
    if (billMatch == null) return null;
    return SmartSuggestion(
      match: billMatch,
      icon: Icons.event_repeat,
      hintKey: PrjLocaleKeys.transaction_monthly_income_match_hint,
    );
  }

  @override
  String get suggestionCurrencyCode => currencyCode.value;

  @override
  Future<void> applyActiveSuggestion() async {
    final billMatch = billMatchSuggestion.value;
    if (billMatch != null) await applyBillMatch(billMatch);
  }

  @override
  void dismissActiveSuggestion() => dismissBillMatch();

  int? _pendingScrollIndex;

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
    final settings = await getIt<GetProfileSettingsUseCase>().call();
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
      _scrollToSelected();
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
      _scrollToSelected();
    }
  }

  @override
  Future<void> submitForm(BuildContext context) => _performSubmitForm(context);
}
