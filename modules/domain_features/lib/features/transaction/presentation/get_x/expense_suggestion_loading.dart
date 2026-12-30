part of 'expense_form_controller.dart';

extension _ExpenseSuggestionLoading on ExpenseFormController {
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

  void _publishFallbackSuggestions() {
    if (merchantMatchSuggestion.value == null) {
      locationMatchSuggestion.value =
          _lastLocationMatch?.id == _dismissedLocationMatchId
          ? null
          : _lastLocationMatch;
      billMatchSuggestion.value = _lastBillMatch;
    }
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

  Future<void> _refreshLocationSuggestionIfMoved() async {
    if (!_locationSuggestionLoaded) return;
    if (!getIt<UserLevelProvider>().status.canUseAiSmartEntry) return;

    final position = await _locationAccess.currentPosition();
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

    final lastKnown = await _locationAccess.lastKnownPosition();
    if (lastKnown != null) {
      _applyLocationFix(lastKnown.latitude, lastKnown.longitude);
    }

    // Fire the real GPS lock in the background so the cached fix above (if
    // any) isn't held up waiting for it.
    unawaited(_refreshWithCurrentPosition());
  }

  Future<void> _refreshWithCurrentPosition() async {
    final position = await _locationAccess.currentPosition();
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
}
