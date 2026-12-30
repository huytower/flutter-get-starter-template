import 'dart:async';

import 'package:cc_sdk/export_cc_sdk.dart' hide getIt;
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
import '../../../../core/location/area_location_policy.dart';
import '../../../../core/location/online_location_access.dart';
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

part 'expense_category_actions.dart';
part 'expense_category_scroll.dart';
part 'expense_suggestion_loading.dart';
part 'expense_form_submission.dart';
part 'expense_suggestion_actions.dart';
part 'expense_category_selection.dart';
part 'expense_initialization.dart';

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
    this._locationAccess,
  );

  @override
  void clearFeatureStateForAccount() => _clearExpenseAccountState();

  final QuickEntryHandler quickEntryHandler;
  final OnlineLocationAccess _locationAccess;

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
    _hasLocationTabActive = true;
    loadSuggestions();
    refreshTimeBasedSuggestion();
    refreshLocationSuggestion();
    restoreActiveTabSuggestions();
  }

  @override
  void onTabDeactivated() {
    _hasLocationTabActive = false;
    _invalidateLocationRequest();
    super.onTabDeactivated();
    hideSuggestionsWhileInactive();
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

  CcGeoPosition? _currentPosition;
  bool _hasLocationTabActive = false;
  int _locationRequestRevision = 0;
  Timer? _locationExpiryTimer;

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

  int? _pendingScrollIndex;

  List<BudgetLimitStatsEntity> get budgets {
    if (Get.isRegistered<BudgetLimitController>()) {
      return Get.find<BudgetLimitController>().budgets;
    }
    return [];
  }

  @override
  void loadForEdit(TransactionEntity transaction) {
    super.loadForEdit(transaction);
    _resolveCategoryForEdit(transaction);
  }

  CategoryEntity? getCachedCategoryById(String id) {
    return _cachedCategories.firstWhereOrNull((c) => c.id == id);
  }

  @override
  void onClose() {
    _invalidateLocationRequest();
    _merchantMatchDebounce?.cancel();
    noteController.removeListener(_onNoteChanged);
    categoryScrollController.dispose();
    WidgetsBinding.instance.removeObserver(this);
    quickEntry.disposeQuickEntry();
    super.onClose();
  }

  @override
  void clearCategorySelection() {
    selectedCategory.value = null;
    selectedBudget.value = null;
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    super.didChangeAppLifecycleState(state);
    if (state == AppLifecycleState.resumed) {
      _refreshLocationSuggestionIfMoved();
    } else {
      _invalidateLocationRequest();
    }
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
    if (locationMatch != null) {
      return SmartSuggestion(
        match: locationMatch,
        icon: Icons.place,
        hintKey: PrjLocaleKeys.transaction_location_match_hint,
      );
    }
    if (billMatch != null) {
      return SmartSuggestion(
        match: billMatch,
        icon: Icons.event_repeat,
        hintKey: PrjLocaleKeys.transaction_bill_match_hint,
      );
    }
    return null;
  }

  @override
  String get suggestionCurrencyCode => currencyCode.value;

  Future<void> loadSuggestions() => _doLoadSuggestions();
  @override
  void applyResolvedCategory(CategoryEntity category) =>
      _doApplyResolvedCategory(category);
  @override
  Future<void> onReset() => _doOnReset();
  void setCategory(CategoryEntity category) => _doSetCategory(category);
  void setBudget(BudgetLimitEntity budget) => _doSetBudget(budget);
  void refreshTimeBasedSuggestion() => _doRefreshTimeBasedSuggestion();
  void dismissMerchantMatch() => _doDismissMerchantMatch();
  Future<void> applyMerchantMatch(TransactionEntity match) =>
      _doApplyMerchantMatch(match);
  @override
  void applySuggestedCategory(String categoryId) =>
      _doApplySuggestedCategory(categoryId);
  Future<void> refreshLocationSuggestion() => _doRefreshLocationSuggestion();
  void hideSuggestionsWhileInactive() => _doHideSuggestionsWhileInactive();
  void restoreActiveTabSuggestions() => _doRestoreActiveTabSuggestions();
  void dismissLocationMatch() => _doDismissLocationMatch();
  void dismissBillMatch() => _doDismissBillMatch();
  @override
  Future<void> applyActiveSuggestion() => _doApplyActiveSuggestion();
  @override
  void dismissActiveSuggestion() => _doDismissActiveSuggestion();
  Future<void> applyLocationMatch(TransactionEntity match) =>
      _doApplyLocationMatch(match);
  Future<void> applyBillMatch(TransactionEntity match) =>
      _doApplyBillMatch(match);
  @override
  Future<void> submitForm(BuildContext context) => _doSubmitForm(context);
  @override
  void onInit() {
    super.onInit();
    _initializeExpense();
  }
}
