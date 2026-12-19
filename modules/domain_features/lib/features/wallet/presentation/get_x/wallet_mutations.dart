part of 'wallet_controller.dart';

extension _WalletMutations on WalletController {
  Future<void> _addWallet({
    required String name,
    required int initialBalance,
    required int iconCode,
    required String type,
    String? categoryId,
    WalletCardType cardType = WalletCardType.debit,
  }) async {
    if (type == WalletType.emergencyFund &&
        !await _emergencyFund.hasUnlocked()) {
      errorMessage.value = el.tr(
        PrjLocaleKeys.wallet_emergency_fund_locked_hint,
      );
      return;
    }

    final now = DateTime.now();
    final newWallet = WalletEntity(
      id: now.microsecondsSinceEpoch.toString(),
      name: name,
      balance: initialBalance,
      iconCode: iconCode,
      type: type,
      cardType: cardType,
      categoryId: categoryId,
      createdAt: now,
      updatedAt: now,
      displayOrder: wallets.length,
      currencyCode: currencyCode.value,
    );

    final result = await _repository.addWallet(newWallet);
    result.when((_) {
      wallets.add(newWallet);
      _bookBalances[newWallet.id] = newWallet.balance;
      _calculateTotalBalance();
      layoutStatus.value = CcLayoutStatus.success;
      effects.added(newWallet);
    }, (error) => errorMessage.value = error.message);
  }

  Future<void> _updateWallet(WalletEntity wallet) async {
    final index = wallets.indexWhere((e) => e.id == wallet.id);
    final original = index != -1 ? wallets[index] : null;
    // Once a wallet has activity its opening balance and currency are fixed.
    final keepOpening =
        original != null &&
        walletHasTransactions(wallet.id) &&
        bookBalanceOf(wallet.id) != 0;
    final toSave = WalletEntity(
      id: wallet.id,
      name: wallet.name,
      balance: keepOpening ? original.balance : wallet.balance,
      iconCode: wallet.iconCode,
      type: wallet.type,
      cardType: wallet.cardType,
      displayOrder: wallet.displayOrder,
      createdAt: wallet.createdAt,
      updatedAt: DateTime.now(),
      categoryId: wallet.categoryId,
      currencyCode: keepOpening ? original.currencyCode : wallet.currencyCode,
    );

    final result = await _repository.updateWallet(toSave);
    result.when((_) {
      if (original == null) return;
      _bookBalances[wallet.id] =
          bookBalanceOf(wallet.id) + (toSave.balance - original.balance);
      wallets[index] = toSave;
      _calculateTotalBalance();
      effects.updated(toSave, original);
    }, (error) => errorMessage.value = error.message);
  }

  Future<WalletDeleteOutcome> _deleteWallet(String id) async {
    final wallet = wallets.firstWhereOrNull((w) => w.id == id);
    if (wallet == null) return WalletDeleteOutcome.error;
    if (!canDeleteWallet(wallet)) return WalletDeleteOutcome.protected;
    if (wallet.type != WalletType.investment && _walletsWithTxns.contains(id)) {
      return WalletDeleteOutcome.notEmpty;
    }

    final softDelete = await _ledger.removeTransactionsOf(id);
    if (softDelete.isError()) {
      errorMessage.value = el.tr(softDelete.tryGetError()!.message);
      return WalletDeleteOutcome.error;
    }
    final result = await _repository.deleteWallet(id);
    if (result.isError()) {
      errorMessage.value = result.tryGetError()!.message;
      return WalletDeleteOutcome.error;
    }

    wallets.removeWhere((e) => e.id == id);
    _walletsWithTxns.remove(id);
    _bookBalances.remove(id);
    _calculateTotalBalance();
    effects.removed(id);

    layoutStatus.value = wallets.isEmpty
        ? CcLayoutStatus.empty
        : CcLayoutStatus.success;
    return WalletDeleteOutcome.success;
  }

  void _calculateTotalBalance() {
    final totals = WalletTotals.of(
      wallets,
      displayBalanceOf: displayBookBalanceOf,
      statsOf: investmentStatsOf,
      monthlyStatsOf: monthlyInvestmentStatsOf,
    );
    totalBalance.value = totals.total;
    liquidBalance.value = totals.liquid;
    investmentBalance.value = totals.allTimeInvested;
    allTimeInvested.value = totals.allTimeInvested;
    allTimeReturned.value = totals.allTimeReturned;
    monthlyInvested.value = totals.monthlyInvested;
    monthlyReturned.value = totals.monthlyReturned;
    investmentRoiPercent.value = totals.roiPercent;
    investmentBreakevenPercent.value = totals.breakevenPercent;
    monthlyRoiPercent.value = totals.monthlyRoiPercent;
    monthlyBreakevenPercent.value = totals.monthlyBreakevenPercent;
    emergencyFundBalance.value = totals.emergencyFund;
    liabilityBalance.value = 0;
  }
}
