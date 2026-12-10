import 'package:domain_features/core/domain/entities/wallet_entity.dart';

import '../../../../core/budget/budget_name_helper.dart';

/// The investment positions the form offers: [byId] holds every investment
/// wallet once (so a deleted position can be told apart), [items] the same
/// without duplicates by display name, newest first.
class InvestmentAssetList {
  const InvestmentAssetList._(this.byId, this.items);

  final Map<String, WalletEntity> byId;
  final List<WalletEntity> items;

  /// [categoryNames] maps a category id to its name key, for wallets that
  /// have a category id but no name key yet.
  static InvestmentAssetList build(
    List<WalletEntity> parentWallets,
    Map<String, String> categoryNames,
  ) {
    // Resolve categoryNameKey for wallets that have categoryId but
    // no categoryNameKey (common for wallets added via TransactionController
    // which does not resolve categoryNameKey on load).
    final resolvedWallets = [
      for (final w in parentWallets)
        if (w.type == WalletType.investment &&
            w.categoryId != null &&
            w.categoryNameKey == null)
          w.copyWith(categoryNameKey: categoryNames[w.categoryId])
        else
          w,
    ];

    // Deduplicate by ID to ensure consistency with investment_list_page logic
    // and avoid ghost items from stale sync states.
    final uniqueAssets = <String, WalletEntity>{};
    for (final w in resolvedWallets) {
      if (w.type == WalletType.investment) {
        uniqueAssets[w.id] = w;
      }
    }

    final assets = uniqueAssets.values.toList();

    assets.sort((a, b) {
      final timeCompare = b.updatedAt.compareTo(a.updatedAt);
      if (timeCompare != 0) return timeCompare;
      return a.displayOrder.compareTo(b.displayOrder);
    });

    // Deduplicate by resolved display name so that multiple wallets
    // mapping to the same name (e.g. "Cổ phiếu" and "Stock" both
    // resolving to "Stock" in English) are not shown as separate items.
    final seen = <String, WalletEntity>{};
    for (final w in assets) {
      final displayName = BudgetNameHelper.getDisplayName(
        name: w.name,
        categoryNameKey: w.categoryNameKey,
      );
      seen.putIfAbsent(displayName, () => w);
    }
    final deduped = seen.values.toList();

    return InvestmentAssetList._(uniqueAssets, deduped);
  }
}
