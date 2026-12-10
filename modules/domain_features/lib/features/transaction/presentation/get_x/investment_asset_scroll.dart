import 'package:cc_sdk_ui/export_cc_sdk_ui.dart';
import 'package:domain_features/core/domain/entities/wallet_entity.dart';
import 'package:domain_features/core/presentation/helper/asset_card_metrics.dart';
import 'package:domain_features/features/category/export_category.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import 'transaction_form_controller.dart';

/// Brings the selected position (or the category of a new one) into view in
/// the asset row of the investment form.
mixin InvestmentAssetScroll on TransactionFormController {
  RxList<dynamic> get mergedItems;
  Rx<String?> get selectedInvestmentWalletId;
  Rx<CategoryEntity?> get selectedCategory;
  ScrollController get assetRowScrollController;

  void revealSelectedAsset() {
    if (mergedItems.isEmpty) return;

    final walletId = selectedInvestmentWalletId.value;
    final categoryId = selectedCategory.value?.id;

    int index = -1;
    if (walletId != null) {
      index = mergedItems.indexWhere(
        (i) => i is WalletEntity && i.id == walletId,
      );
    }
    if (index == -1 && categoryId != null) {
      index = mergedItems.indexWhere(
        (i) => i is CategoryEntity && i.id == categoryId,
      );
    }
    if (index == -1) return;

    WidgetsBinding.instance.addPostFrameCallback(
      (_) => CcScrollReveal.reveal(
        scrollController: assetRowScrollController,
        index: index,
        itemWidth: AssetCardMetrics.width,
        itemGap: AssetCardMetrics.gap,
        leadingPadding: CcPaddingParams.PAGE_XS,
      ),
    );
  }
}
