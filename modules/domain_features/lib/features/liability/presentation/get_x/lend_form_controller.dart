import 'package:domain_features/core/domain/entities/liability_entity.dart';
import 'package:domain_features/features/category/export_category.dart';
import 'package:easy_localization/easy_localization.dart' as el;
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:injectable/injectable.dart';
import 'package:message/export_message.dart';

import '../../../../core/constant/currency_constants.dart';
import '../../../../core/constant/money_constants.dart';
import '../../../../core/di/di.dart';
import '../../../../core/quick_entry/quick_entry_intent.dart';
import '../../../../core/quick_entry/quick_entry_intent_util.dart';
import '../../../profile/domain/usecases/get_profile_settings_usecase.dart';
import '../../domain/entities/liability_balance_entity.dart';
import '../../domain/usecases/get_liability_balances_usecase.dart';
import '../get_x/liability_base_form_controller.dart';
import '../get_x/liability_installment_draft.dart';
import '../get_x/liability_installment_input.dart';
import '../get_x/liability_list_controller.dart';
import '../get_x/liability_payment_submit.dart';

/// Consolidated Lend form: handles completing a new loan's details (Lend)
/// or recording additional lending against existing loan records.
@lazySingleton
class LendFormController extends LiabilityBaseFormController
    with LiabilityInstallmentInput, LiabilityPaymentSubmit {
  LendFormController(super.quickEntryHandler, super.reminderSync);

  @override
  String get quickEntryCategoryType => CategoryType.liability;

  @override
  List<String> get quickEntryCategoryGroupIds => [
    CategorySeed.debtLoanLendGroupId,
  ];

  final RxList<int> quickAmounts = <int>[].obs;

  @override
  void onTabActivated() {
    loadSuggestions();
  }

  Future<void> loadSuggestions() async {
    final settings = await getIt<GetProfileSettingsUseCase>().call();
    final suggestions = MoneyConstants.getLiabilitySuggestions(
      settings.birthYear,
      currencyCode: currencyCode.value,
    );
    quickAmounts.assignAll(suggestions);
  }

  final String direction = LiabilityDirection.lend;

  @override
  String get quickEntryDirection => direction;

  final Rx<CategoryEntity?> selectedCategory = Rx<CategoryEntity?>(null);
  @override
  final RxInt categoryKey = 0.obs;
  @override
  final Rx<String?> pendingPrefillCategoryId = Rx<String?>(null);
  @override
  final RxString repaymentMethod = LiabilityRepaymentMethod.lumpSum.obs;
  @override
  final Rx<DateTime?> finalDueDate = Rx<DateTime?>(null);
  @override
  final RxList<LiabilityInstallmentDraft> installmentDrafts =
      <LiabilityInstallmentDraft>[].obs;
  @override
  final RxBool reminderBeforeDueDate = false.obs;

  @override
  final RxList<LiabilityBalanceEntity> liabilityBalances =
      <LiabilityBalanceEntity>[].obs;
  @override
  final RxList<LiabilityBalanceEntity> mergedItems =
      <LiabilityBalanceEntity>[].obs;
  @override
  final RxBool hasLoadingMerged = true.obs;
  @override
  final RxnString selectedLiabilityId = RxnString();

  @override
  final ScrollController assetRowScrollController = ScrollController();

  @override
  final RxnInt editingInstallmentIndex = RxnInt();

  /// The asset row is empty until the user creates their first loan/record, so
  /// there is nothing a parsed quick entry could be saved into.
  @override
  bool get quickEntryHasSelectableCategory => mergedItems.isNotEmpty;

  /// Only categories carried by an existing lend record are selectable — the
  /// seeded category list would otherwise make any known category look valid.
  @override
  List<String> get quickEntryAvailableCategoryIds => mergedItems
      .map((b) => b.liability.categoryId)
      .whereType<String>()
      .toSet()
      .toList();

  @override
  void onInit() {
    super.onInit();
    _loadAll();
    follow(CurrencyConstants.onCurrencyChanged, (_) => loadSuggestions());

    // Listen to liability list changes to sync with deletions from list page
    if (Get.isRegistered<LiabilityListController>()) {
      final listController = Get.find<LiabilityListController>();
      follow(listController.liabilities, (_) {
        loadLiabilities();
      });
    }
  }

  bool get canSubmit {
    if (selectedLiabilityId.value == null) return false;
    if (amountStr.value == '0' || amountStr.value.isEmpty) return false;
    if (selectedWalletId.value == null) return false;
    if (exceedsOutstanding) return false;

    return true;
  }

  Future<void> _loadAll() async {
    hasLoadingMerged.value = true;
    final settings = await getIt<GetProfileSettingsUseCase>().call();
    quickEntry.hasVip.value = settings.hasVipAccess;
    await loadSuggestions();
    await loadLiabilities();
    hasLoadingMerged.value = false;
    if (!isClosed) quickEntry.initQuickEntry(); // closed meanwhile
  }

  Future<void> loadLiabilities() async {
    final result = await getIt<GetLiabilityBalancesUseCase>().call();
    result.when((balances) {
      liabilityBalances.assignAll(balances);
      final filtered = balances.where((b) => b.liability.hasLend).toList();

      filtered.sort(
        (a, b) => b.liability.updatedAt.compareTo(a.liability.updatedAt),
      );

      mergedItems.assignAll(filtered);

      if (selectedLiabilityId.value != null) {
        final stillExists = mergedItems.any(
          (b) => b.liability.id == selectedLiabilityId.value,
        );
        if (!stillExists) {
          selectedLiabilityId.value = null;
          selectedCategory.value = null;
        }
      }

      if (selectedLiabilityId.value == null && mergedItems.isNotEmpty) {
        selectLiability(mergedItems.first, resetAmount: false);
      }
    }, (_) {});
  }

  @override
  void selectLiability(
    LiabilityBalanceEntity balance, {
    bool resetAmount = true,
    String? amount,
  }) {
    if (selectedLiabilityId.value == balance.liability.id) return;

    selectedLiabilityId.value = balance.liability.id;

    // Only auto-default the wallet if the user hasn't selected one yet.
    // This allows flexible cross-wallet lending/collection.
    if (selectedWalletId.value == null) {
      selectedWalletId.value = balance.liability.walletId;
    }

    // Handle amount: prefer explicit amount, then reset if requested
    if (amount != null) {
      amountStr.value = amount;
    } else if (resetAmount) {
      amountStr.value = '0';
    }

    _loadCategoryForLoan(balance.liability.categoryId);

    if (balance.liability.principalAmount > 0) {
      installmentDrafts.clear();
      finalDueDate.value = null;
    }
  }

  Future<void> _loadCategoryForLoan(String categoryId) async {
    final result = await getIt<GetCategoriesUseCase>().call();
    result.when((categories) {
      selectedCategory.value = categories.firstWhereOrNull(
        (c) => c.id == categoryId,
      );
    }, (_) {});
  }

  @override
  void onClose() {
    for (final draft in installmentDrafts) {
      draft.dispose();
    }
    assetRowScrollController.dispose();
    quickEntry.disposeQuickEntry();
    super.onClose();
  }

  @override
  void clearCategorySelection() {
    selectedCategory.value = null;
    selectedLiabilityId.value = null;
  }

  @override
  void clearFormOnLogout() {
    super.clearFormOnLogout();
    liabilityBalances.clear();
    selectedCategory.value = null;
  }

  void setCategory(CategoryEntity category) {
    selectedCategory.value = category;
    pendingPrefillCategoryId.value = null;
  }

  @override
  final Rx<LiabilityDirectionForm> action = LiabilityDirectionForm.increase.obs;

  @override
  void setAction(LiabilityDirectionForm value) {
    if (action.value == value) return;
    action.value = value;
    // Clearing current selection when switching actions ensures the item picker
    // re-filters correctly and the form doesn't carry over irrelevant state.
    selectedLiabilityId.value = null;
    selectedCategory.value = null;
    loadLiabilities();
  }

  @override
  void applyResolvedCategory(CategoryEntity category) {
    selectedCategory.value = category;
  }

  @override
  void applyQuickEntryIntent(QuickEntryIntent intent, String text) {
    if (intent != QuickEntryIntent.lend) return;

    setAction(
      QuickEntryIntentUtil.hasLendCollection(text)
          ? LiabilityDirectionForm.decrease
          : LiabilityDirectionForm.increase,
    );
  }

  @override
  String? composeNote() {
    final userNote = super.composeNote();
    final subsegment = action.value == LiabilityDirectionForm.increase
        ? el.tr(PrjLocaleKeys.transaction_liability_direction_lend)
        : el.tr(PrjLocaleKeys.transaction_record_collect);

    if (userNote == null || userNote.isEmpty) return subsegment;
    return '$subsegment · $userNote';
  }

  @override
  Future<void> onReset() async {
    selectedCategory.value = null;
    categoryKey.value++;
    repaymentMethod.value = LiabilityRepaymentMethod.lumpSum;
    finalDueDate.value = null;
    reminderBeforeDueDate.value = false;
    for (final draft in installmentDrafts) {
      draft.dispose();
    }
    installmentDrafts.clear();
    selectedLiabilityId.value = null;
    await loadLiabilities();
    quickEntry.resetQuickEntry();
  }
}
