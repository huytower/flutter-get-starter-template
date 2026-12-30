part of 'expense_form_controller.dart';

extension _ExpenseSuggestionActions on ExpenseFormController {
  Future<void> _doLoadSuggestions() async {
    final settings = await getIt<GetProfileSettingsUseCase>().call();
    currencyCode.value = settings.currencyCode;
    final suggestions = MoneyConstants.getExpenseSuggestions(
      settings.birthYear,
      currencyCode: currencyCode.value,
    );
    quickAmounts.assignAll(suggestions);
  }

  void _doRefreshTimeBasedSuggestion() {
    timeBasedSuggestedCategoryId = suggestExpenseCategoryIdForHour(
      DateTime.now().hour,
    );
  }

  void _doDismissMerchantMatch() {
    merchantMatchSuggestion.value = null;
    _publishFallbackSuggestions();
  }

  /// Pre-fills category/amount/wallet from the fuzzy-matched past expense —
  /// same "prefill, user still confirms" contract as [applyTemplate].
  Future<void> _doApplyMerchantMatch(TransactionEntity match) async {
    await prefillFromTransaction(match);
    merchantMatchSuggestion.value = null;
    locationMatchSuggestion.value = null;
    billMatchSuggestion.value = null;
  }

  void _doApplySuggestedCategory(String categoryId) {
    pendingPrefillCategoryId.value = categoryId;
    categoryKey.value++;
  }

  Future<void> _doRefreshLocationSuggestion() async {
    if (!_canUseLocation || _locationSuggestionLoaded) return;
    _locationSuggestionLoaded = true;

    locationMatchSuggestion.value = null;
    _lastLocationMatch = null;
    _currentPosition = null;
    billMatchSuggestion.value = null;
    _lastBillMatch = null;
    final billLoad = _loadMonthlyBillSuggestion();
    await _loadRecentExpenses();
    await _loadLocationSuggestion();
    await billLoad;
  }

  void _doHideSuggestionsWhileInactive() {
    merchantMatchSuggestion.value = null;
    locationMatchSuggestion.value = null;
    billMatchSuggestion.value = null;
  }

  void _doRestoreActiveTabSuggestions() {
    _publishFallbackSuggestions();
  }

  void _doDismissLocationMatch() {
    _dismissedLocationMatchId = locationMatchSuggestion.value?.id;
    locationMatchSuggestion.value = null;
  }

  void _doDismissBillMatch() {
    billMatchSuggestion.value = null;
  }

  Future<void> _doApplyActiveSuggestion() async {
    final merchantMatch = merchantMatchSuggestion.value;
    if (merchantMatch != null) {
      await applyMerchantMatch(merchantMatch);
      return;
    }
    final locationMatch = locationMatchSuggestion.value;
    if (locationMatch != null) {
      await applyLocationMatch(locationMatch);
      return;
    }
    final billMatch = billMatchSuggestion.value;
    if (billMatch != null) await applyBillMatch(billMatch);
  }

  void _doDismissActiveSuggestion() {
    if (merchantMatchSuggestion.value != null) {
      dismissMerchantMatch();
    } else if (locationMatchSuggestion.value != null) {
      dismissLocationMatch();
    } else {
      dismissBillMatch();
    }
  }

  Future<void> _doApplyLocationMatch(TransactionEntity match) async {
    await prefillFromTransaction(match);
    locationMatchSuggestion.value = null;
    _lastLocationMatch = null;
    _dismissedLocationMatchId = null;
  }

  Future<void> _doApplyBillMatch(TransactionEntity match) async {
    await prefillFromTransaction(match);
    billMatchSuggestion.value = null;
    _lastBillMatch = null;
  }
}
