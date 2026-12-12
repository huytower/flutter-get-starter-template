import 'package:theme/export_theme.dart';

import '../../../../core/domain/entities/wallet_entity.dart';

/// The Pop icon of a wallet card, by wallet type.
abstract final class WalletPopIcons {
  static String of(String type) => switch (type) {
    WalletType.cash => PrjPopIcons.moneybag,
    WalletType.bank => PrjPopIcons.bankCard,
    WalletType.ewallet => PrjPopIcons.electronicWallet,
    WalletType.emergencyFund => PrjPopIcons.emergencyFund,
    _ => PrjPopIcons.wallet,
  };
}
