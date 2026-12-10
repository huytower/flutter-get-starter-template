import 'package:cc_sdk_data/export_cc_sdk_data.dart';
import 'package:domain_features/core/domain/entities/wallet_entity.dart';
import 'package:injectable/injectable.dart';
import 'package:multiple_result/multiple_result.dart';

import '../entities/wallet_delete_outcome.dart';
import '../repositories/wallet_repository.dart';
import '../usecases/delete_wallet_usecase.dart';
import 'emergency_fund_access.dart';

/// The writes behind the wallet screens: building the entity to save, saving
/// it, and the rules around it (emergency-fund lock, fixed opening balance).
/// The controller keeps the on-screen state in step with what this returns.
@lazySingleton
class WalletMutations {
  WalletMutations(this._repository, this._deleteWallet, this._emergencyFund);

  final WalletRepository _repository;
  final DeleteWalletUseCase _deleteWallet;
  final EmergencyFundAccess _emergencyFund;

  /// False for an emergency-fund wallet the user has not unlocked yet.
  Future<bool> canAdd(String type) async =>
      type != WalletType.emergencyFund || await _emergencyFund.hasUnlocked();

  WalletEntity create({
    required String name,
    required int initialBalance,
    required int iconCode,
    required String type,
    required int displayOrder,
    required String currencyCode,
    String? categoryId,
  }) {
    final now = DateTime.now();
    return WalletEntity(
      id: now.microsecondsSinceEpoch.toString(),
      name: name,
      balance: initialBalance,
      iconCode: iconCode,
      type: type,
      categoryId: categoryId,
      createdAt: now,
      updatedAt: now,
      displayOrder: displayOrder,
      currencyCode: currencyCode,
    );
  }

  /// [wallet] as it will be saved. Once a wallet has activity ([original] is
  /// given) its opening balance and currency are fixed.
  WalletEntity prepareUpdate(WalletEntity wallet, {WalletEntity? original}) =>
      WalletEntity(
        id: wallet.id,
        name: wallet.name,
        balance: original?.balance ?? wallet.balance,
        iconCode: wallet.iconCode,
        type: wallet.type,
        createdAt: wallet.createdAt,
        updatedAt: DateTime.now(),
        categoryId: wallet.categoryId,
        currencyCode: original?.currencyCode ?? wallet.currencyCode,
      );

  /// Saves [ordered] with display orders 0..n-1 and returns the saved copies.
  Future<List<WalletEntity>> saveOrder(List<WalletEntity> ordered) async {
    final saved = <WalletEntity>[];
    for (var i = 0; i < ordered.length; i++) {
      final updated = ordered[i].copyWith(
        displayOrder: i,
        updatedAt: DateTime.now(),
      );
      await _repository.updateWallet(updated);
      saved.add(updated);
    }
    return saved;
  }

  Future<Result<void, CcFailure>> add(WalletEntity wallet) =>
      _repository.addWallet(wallet);

  Future<Result<void, CcFailure>> update(WalletEntity wallet) =>
      _repository.updateWallet(wallet);

  Future<Result<WalletDeleteOutcome, CcFailure>> delete(String id) =>
      _deleteWallet(id);
}
