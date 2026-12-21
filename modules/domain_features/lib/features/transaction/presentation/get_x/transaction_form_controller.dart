import 'dart:async';

import 'package:cc_sdk_ui/export_cc_sdk_ui.dart';
import 'package:domain_features/core/contracts/financial_refresh_provider.dart';
import 'package:domain_features/core/domain/entities/category_entity.dart';
import 'package:domain_features/core/domain/entities/transaction_entity.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../../core/constant/currency_constants.dart';
import '../../../../core/di/di.dart';
import '../../../../core/get_x/followed_workers_mixin.dart';
import '../../../../core/get_x/prj_get_controller.dart';
import '../../../../core/presentation/helper/last_entry_wallet.dart';
import '../../../../core/presentation/helper/transaction_form_helpers.dart';
import '../../../../core/quick_entry/quick_entry_host.dart';
import '../../../../core/quick_entry/quick_entry_intent.dart';
import '../../../profile/domain/usecases/get_profile_settings_usecase.dart';
import 'quick_entry_session.dart';
import 'transaction_controller.dart';
import 'wallet_selection_mixin.dart';

part 'transaction_form_keyboard.dart';

abstract class TransactionFormController extends PrjGetController
    with WalletSelectionMixin, FollowedWorkersMixin
    implements QuickEntryHost {
  int _accountRevision = 0;
  int get accountRevision => _accountRevision;

  /// Drops the previous account's draft without reading or saving its defaults.
  void clearForAccount() {
    _accountRevision++;
    editingTransaction = null;
    onEditSaved = null;
    amountStr.value = '0';
    noteController.clear();
    _hasChosenDate = false;
    date.value = DateTime.now();
    hasSubmitting.value = false;
    showKeypad.value = false;
    hasNoteText.value = false;
    wallets.clear();
    selectedWalletId.value = null;
    quickEntry.resetQuickEntry();
    unawaited(quickEntry.cancelVoiceQuickEntry());
    currencyCode.value = CurrencyConstants.defaultCurrencyCode;
    clearFeatureStateForAccount();
  }

  void clearFeatureStateForAccount() {}

  final RxString amountStr = '0'.obs;
  final TextEditingController noteController = TextEditingController();
  final ScrollController scrollController = ScrollController();
  final GlobalKey amountFieldKey = GlobalKey();

  final Rx<DateTime> date = DateTime.now().obs;

  /// Whether the user (or a quick entry) chose [date] since the last reset.
  bool _hasChosenDate = false;
  final RxBool hasSubmitting = false.obs;
  final RxBool showKeypad = false.obs;
  final RxBool hasNoteText = false.obs;
  final RxString currencyCode = CurrencyConstants.defaultCurrencyCode.obs;

  /// Set (via [loadForEdit]) when this controller instance is editing an
  /// existing transaction rather than recording a new one.
  TransactionEntity? editingTransaction;

  @override
  bool get hasEditing => editingTransaction != null;

  /// Called by [submitForm] after a successful edit — the edit sheet uses
  /// this to close itself instead of the create flow's reset-and-stay.
  VoidCallback? onEditSaved;

  @override
  void onInit() {
    super.onInit();
    _loadWallets();
    _loadCurrency();
    follow(CurrencyConstants.onCurrencyChanged, (_) => _loadCurrency());
    noteController.addListener(_updateNoteState);
    layoutStatus.value = CcLayoutStatus.success;
  }

  Future<void> _loadCurrency() async {
    final settings = await getIt<GetProfileSettingsUseCase>().call();
    currencyCode.value = settings.currencyCode;
  }

  void _updateNoteState() {
    hasNoteText.value = noteController.text.trim().isNotEmpty;
  }

  @override
  void onClose() {
    noteController.removeListener(_updateNoteState);
    noteController.dispose();
    scrollController.dispose();
    super.onClose();
  }

  void _loadWallets() => bindWallets(Get.find<TransactionController>().wallets);

  /// Prefills the form from [transaction] for editing. Category selection is
  /// left to the category picker itself (pass `transaction.categoryId` as
  /// its initial-selection id) so it resolves the real [CategoryEntity] from
  /// its own data source instead of reconstructing one from denormalized
  /// fields here.
  void loadForEdit(TransactionEntity transaction) {
    editingTransaction = transaction;
    amountStr.value = transaction.amount.toString();
    selectedWalletId.value = transaction.walletId;
    ensureValidWalletSelection();
    date.value = transaction.date;
    noteController.text = transaction.note ?? '';
  }

  /// Quick-amount chips shown above the keypad and in the amount field.
  RxList<int> get quickAmounts;

  /// Clears the amount. Borrow and lend override it to clear an installment
  /// draft while one is being edited.
  void handleClear() => amountStr.value = '0';

  /// Applies a tapped quick amount (borrow and lend route it to a draft).
  void handleSuggestion(int value) => amountStr.value = value.toString();

  String? composeNote() {
    return TransactionFormHelpers.composeNote(noteController);
  }

  Future<void> resetForm() async {
    if (!hasEditing) await LastEntryWallet.remember(selectedWalletId.value);
    amountStr.value = '0';
    noteController.clear();
    _hasChosenDate = false;
    date.value = DateTime.now();
    showKeypad.value = false;
    _notifyParentKeypad(false);
    await onReset();
  }

  Future<void> onReset();

  /// Moves an untouched date on to now: a form left open since an earlier day
  /// would otherwise record the new entry on that day.
  void followToday() {
    if (!hasEditing && !_hasChosenDate) date.value = DateTime.now();
  }

  /// The date a quick entry read, or now when it mentions none.
  void setParsedDate(DateTime? parsed) =>
      parsed == null ? followToday() : setDate(parsed);

  void showKeypadAndScroll(
    BuildContext context, {
    GlobalKey? fieldKey,
    BuildContext? scrollTarget,
  }) {
    followToday();
    FocusScope.of(context).unfocus();
    showKeypad.value = true;
    _notifyParentKeypad(true);
    // Wait for the 200ms header collapse animation to complete before scrolling
    Future.delayed(const Duration(milliseconds: 220), () {
      final ctx = scrollTarget ?? (fieldKey ?? amountFieldKey).currentContext;
      if (ctx != null &&
          ctx.mounted &&
          (scrollTarget == null || showKeypad.value)) {
        Scrollable.ensureVisible(
          ctx,
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeOut,
        );
      }
    });
  }

  void hideKeypad() {
    showKeypad.value = false;
    _notifyParentKeypad(false);
  }

  void _notifyParentKeypad(bool open) {
    if (Get.isRegistered<TransactionController>()) {
      Get.find<TransactionController>().hasKeypadOpen.value = open;
    }
  }

  void setDate(DateTime newDate) {
    _hasChosenDate = true;
    date.value = DateTime(
      newDate.year,
      newDate.month,
      newDate.day,
      date.value.hour,
      date.value.minute,
    );
  }

  /// Refreshes all parent controllers concurrently using [Future.wait].
  Future<void> refreshParent() async {
    final futures = <Future<void>>[];

    if (Get.isRegistered<TransactionController>()) {
      final parent = Get.find<TransactionController>();
      futures.add(
        parent.refreshData().then((_) {
          parent.flashWalletSummary();
          _loadWallets();
        }),
      );
    }

    final refresh = getIt<FinancialRefreshProvider>();
    futures.addAll([
      refresh.refreshWallets(showLoading: false),
      refresh.refreshReport(showLoading: false),
      refresh.refreshBudgetLimits(),
      refresh.refreshLiabilityList(),
    ]);

    await Future.wait(futures);
  }

  /// The user came back to this form's tab. Refresh what can go stale while
  /// away (suggestions, regional amounts). Not called on the first visit: the
  /// form loads itself when it is built.
  void onTabActivated() {}

  /// The user moved to another tab. Stops a dictation still running here: the
  /// microphone is one per app, and words heard now belong to no visible form.
  @mustCallSuper
  void onTabDeactivated() {
    unawaited(quickEntry.cancelVoiceQuickEntry());
  }

  bool get canSubmit;

  void clearCategorySelection();

  void submitForm(BuildContext context);

  // ---------------------------------------------------------------------------
  // Quick entry: the controller owns a [QuickEntrySession]; these hooks tell it
  // how this form works. Override only what differs from the default.
  // ---------------------------------------------------------------------------

  QuickEntrySession get quickEntry;

  /// Category type quick entry searches and prefills within.
  String get quickEntryCategoryType;

  /// Further restricts [quickEntryCategoryType] to these `groupId`s (e.g. Loan
  /// only offers the selected direction's group). Null means every enabled
  /// category of that type.
  List<String>? get quickEntryCategoryGroupIds => null;

  /// Bumped to force the category picker to remount and resolve
  /// [pendingPrefillCategoryId] as its initial selection.
  RxInt get categoryKey;

  /// Set right before [categoryKey] is bumped so the remounted picker
  /// resolves this id (same mechanism edit mode uses).
  Rx<String?> get pendingPrefillCategoryId;

  /// Direction ('borrow' / 'lend') for dual-direction forms like Liability;
  /// the cross-tab intent switcher uses it within the same tab kind.
  String get quickEntryDirection => '';

  /// Applies form state for a detected intent (e.g. Investment "contribute").
  void applyQuickEntryIntent(QuickEntryIntent intent, String text) {}

  /// False for Investment, where [applyQuickEntryCategory] is a no-op — a
  /// resolved category would otherwise look tappable when it silently isn't.
  bool get quickEntryShowsCategoryInLabel => true;

  /// Whether this form has at least one row a parsed entry can be recorded
  /// against. Asset-backed forms (investment, borrow, lend) have none until the
  /// user creates an asset, so an entry there must not be auto-saved.
  bool get quickEntryHasSelectableCategory => true;

  /// Category ids a parsed entry may resolve to in this form.
  List<String> get quickEntryAvailableCategoryIds =>
      quickEntry.loadedCategoryIds;

  /// Applies a resolved category id to the picker. Investment overrides this
  /// as a no-op: its category always comes from the chosen asset.
  void applyQuickEntryCategory(String categoryId) =>
      quickEntry.applyCategoryDefault(categoryId);

  /// Applies a category resolved synchronously from the cache.
  void applyResolvedCategory(CategoryEntity category) {}
  void handleKeyPress(String key) => _performHandleKeyPress(key);
  void handleDelete() => _performHandleDelete();
  Future<void> pickDate(BuildContext context) => _performPickDate(context);
}
