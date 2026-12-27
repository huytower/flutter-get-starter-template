part of 'financial_data_sync_service.dart';

extension FinancialCommandActions on FinancialDataSyncService {
  List<FinancialCommandEntry> get _financialCommands {
    pendingCount.value;
    final owner = _userId;
    if (!PrjEnv.enableFinancialCommands || owner == null) return const [];
    return _syncService.commandSync?.entries(owner) ?? const [];
  }

  bool get hasLockedBookCurrency =>
      PrjAppStorage.instance.hasEverReconciled ?? false;

  String? get displayCurrencyCode => PrjAppStorage.instance.displayCurrencyCode;

  Future<void> selectDisplayCurrency(String currency) async {
    PrjAppStorage.instance.displayCurrencyCode = currency;
    await PrjAppStorage.instance.save();
  }

  Future<bool> requestBookCurrency(String currency) async {
    final owner = _userId, epoch = _sessionEpoch;
    if (!PrjEnv.enableFinancialCommands || owner == null) return false;
    final handled =
        await _syncService.commandSync?.requestCurrency(
          owner,
          currency,
          () => _hasSession(owner, epoch),
        ) ??
        false;
    if (_hasSession(owner, epoch)) {
      pendingCount.value = _countPending();
      if (handled) await _refresh.refreshAllLoaded();
    }
    return handled;
  }

  Future<void> _dismissFinancialProposal(String id) async {
    final owner = _userId, epoch = _sessionEpoch;
    if (owner == null) return;
    await _syncService.commandSync?.dismissRejected(owner, id);
    if (!_hasSession(owner, epoch)) return;
    pendingCount.value = _countPending();
    await syncAll();
  }
}
