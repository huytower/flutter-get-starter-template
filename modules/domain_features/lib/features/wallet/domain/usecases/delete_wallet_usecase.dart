import 'package:cc_sdk_data/export_cc_sdk_data.dart';
import 'package:domain_features/core/domain/entities/wallet_entity.dart';
import 'package:injectable/injectable.dart';
import 'package:multiple_result/multiple_result.dart';

import '../entities/wallet_delete_outcome.dart';
import '../repositories/wallet_repository.dart';
import '../services/wallet_deletion_rule.dart';
import '../services/wallet_ledger.dart';

/// Deletes a wallet, enforcing the product rules whoever asks:
/// - Cash and the default bank are protected ([WalletDeletionRule]);
/// - a liquid wallet is deleted only while it has no transactions;
/// - an investment position is always deletable: its open-period transactions
///   are soft-deleted with it (`WalletLedger.removeTransactionsOf`), reconciled
///   ones are kept.
///
/// A refusal is a [Success] carrying the reason ([WalletDeleteOutcome]), not an
/// error: nothing went wrong, the rule said no.
@injectable
class DeleteWalletUseCase {
  DeleteWalletUseCase(this._wallets, this._ledger);

  final WalletRepository _wallets;
  final WalletLedger _ledger;

  Future<Result<WalletDeleteOutcome, CcFailure>> call(String id) async {
    final found = await _wallets.getWallet(id);
    if (found.isError()) return Error(found.tryGetError()!);
    final wallet = found.tryGetSuccess()!;

    if (WalletDeletionRule.isProtected(wallet)) {
      return const Success(WalletDeleteOutcome.protected);
    }
    if (wallet.type != WalletType.investment &&
        await _ledger.hasTransactions(id)) {
      return const Success(WalletDeleteOutcome.notEmpty);
    }

    final softDeleted = await _ledger.removeTransactionsOf(id);
    if (softDeleted.isError()) return Error(softDeleted.tryGetError()!);

    final deleted = await _wallets.deleteWallet(id);
    if (deleted.isError()) return Error(deleted.tryGetError()!);
    return const Success(WalletDeleteOutcome.success);
  }
}
