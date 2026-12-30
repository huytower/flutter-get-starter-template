part of 'expense_form_controller.dart';

extension _ExpenseSuggestionLoading on ExpenseFormController {
  Future<void> _loadRecentExpenses() async {
    final revision = accountRevision;
    final now = DateTime.now();
    final result = await _transactionRepository.getTransactionsByPeriod(
      DateTime(now.year, now.month - 3),
      now,
    );
    if (revision != accountRevision || isClosed) return;
    result.when((transactions) {
      _recentExpenses = transactions
          .where(
            (entry) =>
                entry.type == TransactionType.expense &&
                entry.deletedAt == null,
          )
          .toList();
      _merchantMatcher = MerchantMatcher(_recentExpenses);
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
    if (!AreaLocationPolicy.hasUsablePosition(
      _currentPosition,
      DateTime.now(),
    )) {
      _lastLocationMatch = null;
      _currentPosition = null;
    }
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
    if (!_canUseLocation) return;
    _locationSuggestionLoaded = false;
    await refreshLocationSuggestion();
  }

  Future<void> _loadLocationSuggestion() async {
    if (!_canUseLocation) return;
    final revision = ++_locationRequestRevision;
    final account = accountRevision;
    // The manifest limits Android results to coarse, even if the SDK requests
    // high accuracy. Wait for a fresh fix rather than briefly suggesting the
    // previous place after the user moves to a nearby cafe.
    final position = await _locationAccess.currentPosition();
    if (!_hasCurrentLocationRequest(revision, account)) return;
    if (position == null) {
      _currentPosition = null;
      _lastLocationMatch = null;
      locationMatchSuggestion.value = null;
    } else {
      _applyLocationFix(position);
    }
  }

  void _applyLocationFix(CcGeoPosition position) {
    if (!AreaLocationPolicy.hasUsablePosition(position, DateTime.now())) return;
    _locationExpiryTimer?.cancel();
    final remaining =
        AreaLocationPolicy.maxAge -
        DateTime.now().difference(position.timestamp!);
    _locationExpiryTimer = Timer(
      remaining.isNegative ? Duration.zero : remaining,
      _invalidateLocationRequest,
    );
    _currentPosition = position;
    _lastLocationMatch = findNearbyExpenseMatch(
      lat: position.latitude,
      lng: position.longitude,
      candidates: _recentExpenses,
      accuracyMeters: position.accuracyMeters!,
    );
    _publishFallbackSuggestions();
  }

  bool get _canUseLocation {
    final lifecycle = WidgetsBinding.instance.lifecycleState;
    return _hasLocationTabActive &&
        !isClosed &&
        (lifecycle == null || lifecycle == AppLifecycleState.resumed) &&
        getIt<UserLevelProvider>().status.canUseAiSmartEntry;
  }

  bool _hasCurrentLocationRequest(int revision, int account) =>
      revision == _locationRequestRevision &&
      account == accountRevision &&
      _canUseLocation;

  void _invalidateLocationRequest() {
    _locationExpiryTimer?.cancel();
    _locationRequestRevision++;
    _locationSuggestionLoaded = false;
    _currentPosition = null;
    _lastLocationMatch = null;
    locationMatchSuggestion.value = null;
  }
}
