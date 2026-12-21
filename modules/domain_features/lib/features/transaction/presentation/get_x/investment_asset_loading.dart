part of 'investment_form_controller.dart';

extension _InvestmentAssetLoading on InvestmentFormController {
  Future<void> _loadAll() async {
    hasLoadingMerged.value = true;
    final settings = await _getProfileSettings();
    quickEntry.hasVip.value = settings.hasVipAccess;
    await loadSuggestions();
    await _loadCategories();
    await _recomputeMergedItems();
    hasLoadingMerged.value = false;
  }

  Future<void> _loadCategories() async {
    final result = await _getCategories();
    result.when((categories) {
      _cachedCategories.assignAll(categories);
    }, (error) {});
  }

  /// Refreshes the list of investment assets.
  /// Only shows existing investment wallets (synchronized with investment_list_page),
  /// not base categories from category_settings_page.
  Future<void> _recomputeMergedItems() async {
    final parentWallets = Get.find<TransactionController>().wallets;

    // Resolve categoryNameKey for wallets that have categoryId but
    // no categoryNameKey (common for wallets added via TransactionController
    // which does not resolve categoryNameKey on load).
    final categoryMap = {for (final c in _cachedCategories) c.id: c.nameKey};
    final resolvedWallets = [
      for (final w in parentWallets)
        if (w.type == WalletType.investment &&
            w.categoryId != null &&
            w.categoryNameKey == null)
          w.copyWith(categoryNameKey: categoryMap[w.categoryId])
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

    // Only include investment wallets, not base categories
    // This ensures consistency with investment_list_page
    final List<dynamic> items = [...deduped];
    mergedItems.assignAll(items);

    // A deleted position must not stay selected: its card is gone and an
    // entry for it is refused. An empty list is only a reload in progress.
    final selectedId = selectedInvestmentWalletId.value;
    final hasLostSelection =
        selectedId != null && !uniqueAssets.containsKey(selectedId);
    if (hasLostSelection && parentWallets.isNotEmpty) clearCategorySelection();

    if (selectedInvestmentWalletId.value == null &&
        selectedCategory.value == null &&
        mergedItems.isNotEmpty) {
      final first = mergedItems.first;
      if (first is WalletEntity) {
        selectInvestmentWallet(first);
      }
    } else if (selectedInvestmentWalletId.value != null &&
        selectedCategory.value == null) {
      final wallet = mergedItems.whereType<WalletEntity>().firstWhereOrNull(
        (w) => w.id == selectedInvestmentWalletId.value,
      );
      if (wallet != null) selectInvestmentWallet(wallet);
    }
  }

  /// Centers the selected asset card in the asset row.
  void _revealSelectedAsset() {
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
