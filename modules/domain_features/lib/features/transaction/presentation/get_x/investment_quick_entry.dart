import 'package:cc_sdk/export_cc_sdk.dart' hide getIt;
import 'package:domain_features/core/domain/entities/wallet_entity.dart';
import 'package:domain_features/features/category/export_category.dart';
import 'package:get/get.dart';

import '../../../../core/quick_entry/quick_entry_intent.dart';
import '../../../../core/quick_entry/quick_entry_intent_util.dart';
import '../../domain/entities/investment_direction.dart';
import 'transaction_form_controller.dart';

/// How a parsed quick entry fills the investment form: the matching existing
/// position if there is one, otherwise the category for a new one.
mixin InvestmentQuickEntry on TransactionFormController {
  RxList<dynamic> get mergedItems;
  CategoryEntity? getCachedCategoryById(String id);
  void selectInvestmentWallet(WalletEntity wallet);
  void selectInvestmentCategory(CategoryEntity category);
  void setDirection(InvestmentDirection value);

  /// Pre-fills the investment asset selection from a resolved category id.
  /// If an existing investment wallet matches the category, it selects it.
  /// Otherwise, it selects the base category to prepare for adding a new asset.
  @override
  void applyQuickEntryCategory(String categoryId) {
    final text = quickEntry.quickEntryController.text.toLowerCase();

    // 1. Try to find an existing investment wallet for this category
    final matchingWallets = mergedItems
        .whereType<WalletEntity>()
        .where((w) => w.categoryId == categoryId)
        .toList();

    if (matchingWallets.isNotEmpty) {
      WalletEntity selected = matchingWallets.first;

      // If multiple wallets for this category, try to match by name in the text
      if (matchingWallets.length > 1) {
        for (final w in matchingWallets) {
          if (text.contains(w.name.toLowerCase())) {
            selected = w;
            break;
          }
        }
      }

      '[AI_PARSING] 🎯 Matching existing investment wallet found: ${selected.name}'
          .Log('InvestmentFormController');
      selectInvestmentWallet(selected);
      pendingPrefillCategoryId.value = null;
      return;
    }

    // 2. Fallback to selecting the base category
    final category = getCachedCategoryById(categoryId);
    if (category != null) {
      '[AI_PARSING] 🎯 Matching investment category found: ${category.id}'.Log(
        'InvestmentFormController',
      );
      selectInvestmentCategory(category);
      pendingPrefillCategoryId.value = null;
    }
  }

  /// Investment now supports category pre-filling via [applyQuickEntryCategory].
  @override
  bool get quickEntryShowsCategoryInLabel => true;

  @override
  void applyQuickEntryIntent(QuickEntryIntent intent, String text) {
    if (intent != QuickEntryIntent.investment) return;

    setDirection(
      QuickEntryIntentUtil.hasInvestmentReturn(text)
          ? InvestmentDirection.returnProfit
          : InvestmentDirection.contribute,
    );
  }

  /// The asset row is empty until the user creates their first investment
  /// item, so there is nothing a parsed quick entry could be saved into.
  @override
  bool get quickEntryHasSelectableCategory => mergedItems.isNotEmpty;

  @override
  List<String> get quickEntryAvailableCategoryIds {
    // In Investment, a category is only "available" for quick selection
    // if the user has already created an investment item (Wallet) for it.
    final List<String> ids = mergedItems
        .whereType<WalletEntity>()
        .map((wallet) => wallet.categoryId)
        .whereType<String>()
        .toList();

    return ids;
  }
}
