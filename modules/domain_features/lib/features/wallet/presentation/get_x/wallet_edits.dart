import 'package:cc_sdk_ui/export_cc_sdk_ui.dart';
import 'package:domain_features/core/domain/entities/wallet_entity.dart';
import 'package:easy_localization/easy_localization.dart' as el;
import 'package:message/export_message.dart';

import 'wallet_controller.dart';
import 'wallet_totals_refresh.dart';

/// Creating, changing, reordering and deleting wallets: the write goes
/// through [WalletController.mutations], then the on-screen state and the
/// other features are brought in step. (Exported by wallet_controller.dart.)
extension WalletEdits on WalletController {
  Future<void> reorderInvestments(int oldIndex, int newIndex) async {
    final items = investmentWallets;
    if (newIndex > oldIndex) newIndex -= 1;
    if (oldIndex == newIndex) return;

    final item = items.removeAt(oldIndex);
    items.insert(newIndex, item);

    for (final updated in await mutations.saveOrder(items)) {
      final localIdx = wallets.indexWhere((w) => w.id == updated.id);
      if (localIdx != -1) wallets[localIdx] = updated;
    }

    recalculateTotals();
  }

  Future<void> addWallet({
    required String name,
    required int initialBalance,
    required int iconCode,
    required String type,
    String? categoryId,
  }) async {
    if (!await mutations.canAdd(type)) {
      errorMessage.value = el.tr(
        PrjLocaleKeys.wallet_emergency_fund_locked_hint,
      );
      return;
    }

    final newWallet = mutations.create(
      name: name,
      initialBalance: initialBalance,
      iconCode: iconCode,
      type: type,
      categoryId: categoryId,
      displayOrder: wallets.length,
      currencyCode: currencyCode.value,
    );

    final result = await mutations.add(newWallet);
    result.when((_) {
      wallets.add(newWallet);
      applyBookBalance(newWallet.id, newWallet.balance);
      recalculateTotals();
      layoutStatus.value = CcLayoutStatus.success;
      effects.added(newWallet);
    }, (error) => errorMessage.value = error.message);
  }

  Future<void> updateWallet(WalletEntity wallet) async {
    final index = wallets.indexWhere((e) => e.id == wallet.id);
    final original = index != -1 ? wallets[index] : null;
    // Once a wallet has activity its opening balance and currency are fixed.
    final keepOpening =
        original != null &&
        walletHasTransactions(wallet.id) &&
        bookBalanceOf(wallet.id) != 0;
    final toSave = mutations.prepareUpdate(
      wallet,
      original: keepOpening ? original : null,
    );

    final result = await mutations.update(toSave);
    result.when((_) {
      if (original == null) return;
      applyBookBalance(
        wallet.id,
        bookBalanceOf(wallet.id) + (toSave.balance - original.balance),
      );
      wallets[index] = toSave;
      recalculateTotals();
      effects.updated(toSave, original);
    }, (error) => errorMessage.value = error.message);
  }

  Future<WalletDeleteOutcome> deleteWallet(String id) async {
    final result = await mutations.delete(id);
    if (result.isError()) {
      errorMessage.value = el.tr(result.tryGetError()!.message);
      return WalletDeleteOutcome.error;
    }
    final outcome = result.tryGetSuccess()!;
    if (outcome != WalletDeleteOutcome.success) return outcome;

    wallets.removeWhere((e) => e.id == id);
    forgetWallet(id);
    recalculateTotals();
    effects.removed(id);

    layoutStatus.value = wallets.isEmpty
        ? CcLayoutStatus.empty
        : CcLayoutStatus.success;
    return WalletDeleteOutcome.success;
  }
}
