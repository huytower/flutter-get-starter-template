import 'package:easy_localization/easy_localization.dart' as el;
import 'package:message/export_message.dart';

import '../../../../core/budget/budget_name_helper.dart';
import '../../../../core/domain/entities/category_entity.dart';
import '../../../../core/domain/entities/wallet_entity.dart';
import '../../../liability/domain/entities/liability_balance_entity.dart';
import 'assistant_operation.dart';

class AssistantCatalog {
  const AssistantCatalog(
    this.wallets,
    this.categories, {
    this.allowedAssetTypes = const [],
    this.investments = const [],
    this.liabilities = const [],
    this.balances = const {},
    this.spendable = const {},
    this.balanceCurrency,
  });

  final List<String> allowedAssetTypes;
  final List<WalletEntity> investments;
  final List<LiabilityBalanceEntity> liabilities;
  final List<WalletEntity> wallets;

  WalletEntity? investment(String? id) {
    for (final item in investments) {
      if (item.id == id) return item;
    }
    return null;
  }

  LiabilityBalanceEntity? liability(String? id, String? type) {
    for (final item in liabilities) {
      if (item.liability.id == id &&
          (!AssistantOperation.isDebt(type) ||
              item.liability.hasBorrow == AssistantOperation.isBorrow(type)))
        return item;
    }
    return null;
  }

  final Map<String, int> balances;
  final Map<String, int> spendable;
  final String? balanceCurrency;
  final List<CategoryEntity> categories;

  String walletLabel(WalletEntity wallet) {
    if (wallet.type == WalletType.cash) return el.tr(PrjLocaleKeys.wallet_cash);
    if (wallet.type == WalletType.bank && wallet.name.trim().isEmpty) {
      return el.tr(PrjLocaleKeys.wallet_bank);
    }
    return BudgetNameHelper.getDisplayName(
      name: wallet.name,
      categoryNameKey: wallet.categoryNameKey,
    );
  }

  WalletEntity? wallet(String? id) {
    for (final wallet in wallets) {
      if (wallet.id == id) return wallet;
    }
    return null;
  }

  CategoryEntity? category(String? id, String? type) {
    for (final category in categories) {
      if (category.id == id && (type == null || category.type == type)) {
        return category;
      }
    }
    return null;
  }
}
