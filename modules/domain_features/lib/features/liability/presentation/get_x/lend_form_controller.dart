import 'package:cc_sdk/export_cc_sdk.dart' hide getIt;
import 'package:cc_sdk_ui/export_cc_sdk_ui.dart';
import 'package:domain_features/core/contracts/guideline_provider.dart';
import 'package:domain_features/core/domain/entities/liability_entity.dart';
import 'package:domain_features/features/category/export_category.dart';
import 'package:easy_localization/easy_localization.dart' as el;
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:injectable/injectable.dart';
import 'package:message/export_message.dart';

import '../../../../core/constant/currency_constants.dart';
import '../../../../core/constant/money_constants.dart';
import '../../../../core/currency/money_formatter.dart';
import '../../../../core/di/di.dart';
import '../../../../core/presentation/helper/transaction_form_helpers.dart';
import '../../../../core/quick_entry/quick_entry_intent.dart';
import '../../../../core/quick_entry/quick_entry_intent_util.dart';
import '../../../profile/domain/usecases/get_profile_settings_usecase.dart';
import '../../domain/entities/liability_balance_entity.dart';
import '../../domain/usecases/get_liability_balances_usecase.dart';
import '../../domain/usecases/record_liability_payment_usecase.dart';
import '../get_x/liability_base_form_controller.dart';
import '../get_x/liability_installment_draft.dart';
import '../get_x/liability_list_controller.dart';

/// Consolidated Lend form: handles completing a new loan's details (Lend)
/// or recording additional lending against existing loan records.
@lazySingleton
class LendFormController extends LiabilityBaseFormController {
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
  int get principalAmount => int.tryParse(amountStr.value) ?? 0;

  @override
  int get installmentsTotal =>
      installmentDrafts.fold<int>(0, (sum, d) => sum + d.amount.value);

  @override
  bool get canAddInstallment =>
      principalAmount > 0 && installmentsTotal < principalAmount;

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
  void setRepaymentMethod(String value) {
    repaymentMethod.value = value;
  }

  @override
  void setReminderBeforeDueDate(bool value) {
    reminderBeforeDueDate.value = value;
  }

  @override
  Future<void> pickFinalDueDate(BuildContext context) async {
    final picked = await _pickFutureDate(
      context,
      finalDueDate.value ?? DateTime.now(),
    );
    if (picked != null) finalDueDate.value = picked;
  }

  @override
  Future<void> pickInstallmentDueDate(BuildContext context, int index) async {
    final draft = installmentDrafts[index];
    final picked = await _pickFutureDate(context, draft.dueDate.value);
    if (picked != null) draft.dueDate.value = picked;
  }

  Future<DateTime?> _pickFutureDate(
    BuildContext context,
    DateTime initial,
  ) async {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);

    return TransactionFormHelpers.pickDate(
      context,
      initial.isBefore(today) ? today : initial,
      firstDate: today,
      lastDate: DateTime(now.year + 30, 12, 31),
    );
  }

  @override
  void addInstallmentPeriod() {
    if (!canAddInstallment) return;

    final DateTime lastDate;
    if (installmentDrafts.isNotEmpty) {
      lastDate = installmentDrafts.last.dueDate.value;
    } else {
      lastDate = date.value;
    }

    final remaining = principalAmount - installmentsTotal;
    var defaultAmount = installmentDrafts.isNotEmpty
        ? installmentDrafts.first.amount.value
        : 0;
    if (defaultAmount > remaining) defaultAmount = remaining;

    final nextDate = DateTime(lastDate.year, lastDate.month + 1, lastDate.day);

    final newDraft = LiabilityInstallmentDraft(nextDate);
    newDraft.amount.value = defaultAmount;

    installmentDrafts.add(newDraft);
  }

  @override
  void removeInstallmentPeriod(int index) {
    installmentDrafts.removeAt(index).dispose();
    if (editingInstallmentIndex.value == index) {
      hideKeypad();
    }
  }

  @override
  void handleKeyPress(String key) {
    if (editingInstallmentIndex.value != null) {
      final index = editingInstallmentIndex.value!;
      if (index >= installmentDrafts.length) return;

      final draft = installmentDrafts[index];
      String current = draft.amount.value.toString();
      if (current == '0') {
        if (key != '0' && key != '000') current = key;
      } else {
        current += key;
      }

      draft.amount.value = int.tryParse(current) ?? 0;
    } else {
      super.handleKeyPress(key);
    }
  }

  @override
  void handleDelete() {
    if (editingInstallmentIndex.value != null) {
      final index = editingInstallmentIndex.value!;
      if (index >= installmentDrafts.length) return;

      final draft = installmentDrafts[index];
      String current = draft.amount.value.toString();
      if (current.length > 1) {
        current = current.substring(0, current.length - 1);
      } else {
        current = '0';
      }
      draft.amount.value = int.tryParse(current) ?? 0;
    } else {
      super.handleDelete();
    }
  }

  @override
  void handleClear() {
    if (editingInstallmentIndex.value != null) {
      final index = editingInstallmentIndex.value!;
      if (index >= installmentDrafts.length) return;
      installmentDrafts[index].amount.value = 0;
    } else {
      amountStr.value = '0';
    }
  }

  @override
  void handleSuggestion(int value) {
    if (editingInstallmentIndex.value != null) {
      final index = editingInstallmentIndex.value!;
      if (index >= installmentDrafts.length) return;
      installmentDrafts[index].amount.value = value;
    } else {
      amountStr.value = value.toString();
    }
  }

  @override
  void showKeypadForInstallment(BuildContext context, int index) {
    editingInstallmentIndex.value = index;
    showKeypadAndScroll(context);
  }

  @override
  void hideKeypad() {
    super.hideKeypad();
    editingInstallmentIndex.value = null;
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

  @override
  Future<void> submitForm(BuildContext context) async {
    if (hasSubmitting.value || !canSubmit) return;
    hasSubmitting.value = true;

    final liability = mergedItems
        .firstWhereOrNull((b) => b.liability.id == selectedLiabilityId.value)
        ?.liability;
    if (liability == null) {
      hasSubmitting.value = false;
      return;
    }

    final params = RecordLiabilityPaymentParams(
      liabilityId: liability.id,
      hasSettlement: action.value == LiabilityDirectionForm.decrease,
      walletId: selectedWalletId.value ?? '',
      amount: int.tryParse(amountStr.value) ?? 0,
      note: composeNote(),
      date: date.value,
      listedLiability: liability,
      outstandingBalance: selectedBalance?.outstandingBalance,
      schedule: buildSchedule(),
    );

    final result = await getIt<RecordLiabilityPaymentUseCase>().call(params);
    hasSubmitting.value = false;

    result.when(
      (updatedLiability) async {
        final settings = await getIt<GetProfileSettingsUseCase>().call();
        final amount = int.tryParse(amountStr.value) ?? 0;
        final savedAmount = MoneyFormatter.formatWithSymbol(
          amount,
          currencyCode: settings.currencyCode,
        );
        if (!context.mounted) return;
        CcSnackBarHelper.showSuccessSnackBar(
          context: context,
          message: el.tr(
            PrjLocaleKeys.transaction_liability_payment_saved,
            namedArgs: {'amount': savedAmount},
          ),
        );
        await reminderSync.syncAll();
        await resetForm();
        await refreshParent();

        if (getIt<GuidelineProvider>().hasAvailable) {
          getIt<GuidelineProvider>().completeTask('liability');
        }
      },
      (error) {
        '[LIABILITY] ❌ Submit failed | liabilityId=${liability.id} | action=${action.value.name} | ${error.message}'
            .Log(runtimeType.toString());
        CcSnackBarHelper.showErrorSnackBar(
          context: context,
          message: el.tr(error.message),
        );
      },
    );
  }
}
