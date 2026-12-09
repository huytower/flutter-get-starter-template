import 'package:domain_features/core/domain/entities/wallet_entity.dart';

/// Which wallets the user may never delete.
abstract final class WalletDeletionRule {
  /// Id of the built-in bank wallet, listed right after Cash.
  static const String defaultBankId = 'wallet_bank';

  /// Cash and the default bank wallet are protected.
  static bool isProtected(WalletEntity wallet) =>
      wallet.type == WalletType.cash ||
      (wallet.type == WalletType.bank && wallet.id == defaultBankId);
}
