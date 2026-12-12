/// File names (without extension) of the Pop icons in `assets/pop_icons/`
/// that widgets ask for by role. Category icons are looked up by category.
abstract final class PrjPopIcons {
  static const String moneybag = 'moneybag';
  static const String bank = 'bank';
  static const String phone = 'phone';
  static const String wallet = 'wallet';
  static const String bankCard = 'bank_card';
  static const String electronicWallet = 'electronic_wallet';
  static const String emergencyFund = 'emergency_fund';
  static const String camera = 'camera';
  static const String mic = 'mic';
  static const String arrowDown = 'arrow_down';
  static const String arrowUp = 'arrow_up';
  static const String chart = 'chart';
  static const String user = 'user';

  /// The bottom navigation bar's tabs.
  static const String navAllocation = 'nav_allocation';
  static const String navTransaction = 'nav_transaction';
  static const String navProfile = 'nav_profile';

  /// Raster artwork bundled by the app for specific wallet types.
  static String? appAssetOf(String name) => switch (name) {
    bankCard => 'assets/icon/ic_card.webp',
    electronicWallet => 'assets/icon/ic_ewallet.webp',
    emergencyFund => 'assets/icon/ic_emergency_fund.webp',
    _ => null,
  };

  /// The asset path of the icon [name] inside the `theme` package.
  static String assetOf(String name) => 'assets/pop_icons/$name.svg';
}
