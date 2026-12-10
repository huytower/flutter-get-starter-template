import 'dart:async';

import 'package:collection/collection.dart' hide IterableFirstOrNull;
import 'package:domain_features/core/contracts/guideline_provider.dart';
import 'package:domain_features/core/domain/entities/wallet_entity.dart';
import 'package:domain_features/features/category/export_category.dart';
import 'package:domain_features/features/profile/domain/entities/profile_settings_entity.dart';
import 'package:easy_localization/easy_localization.dart' as el;
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:injectable/injectable.dart';
import 'package:message/export_message.dart';

import '../../../../core/constant/currency_constants.dart';
import '../../../../core/constant/money_constants.dart';
import '../../../profile/domain/usecases/get_profile_settings_usecase.dart';
import '../../domain/entities/investment_direction.dart';
import '../../domain/usecases/create_investment_transaction_usecase.dart';
import 'investment_asset_list.dart';
import 'investment_asset_scroll.dart';
import 'investment_quick_entry.dart';
import 'investment_submit.dart';
import 'quick_entry_handler.dart';
import 'quick_entry_session.dart';
import 'transaction_controller.dart';
import 'transaction_form_controller.dart';

@injectable
class InvestmentFormController extends TransactionFormController
    with InvestmentQuickEntry, InvestmentSubmit, InvestmentAssetScroll {
  InvestmentFormController(
    this.getCategories,
    this.getProfileSettings,
    this.createInvestmentTransaction,
    this.guidelineProvider,
    this.quickEntryHandler,
  );

  final QuickEntryHandler quickEntryHandler;

  @override
  late final QuickEntrySession quickEntry = QuickEntrySession(
    this,
    quickEntryHandler,
  );

  @override
  final GuidelineProvider guidelineProvider;

  @override
  final GetCategoriesUseCase getCategories;
  @override
  final GetProfileSettingsUseCase getProfileSettings;

  @override
  Future<ProfileSettingsEntity> loadProfileSettings() => getProfileSettings();
  @override
  final CreateInvestmentTransactionUseCase createInvestmentTransaction;

  @override
  String get quickEntryCategoryType => CategoryType.investment;

  @override
  final Rx<String?> pendingPrefillCategoryId = Rx<String?>(null);

  final RxList<int> quickAmounts = RxList<int>(
    MoneyConstants.budgetQuickAmounts,
  );

  @override
  void onTabActivated() {
    loadSuggestions();
  }

  Future<void> loadSuggestions() async {
    final settings = await getProfileSettings();
    currencyCode.value = settings.currencyCode;
    final suggestions = MoneyConstants.getInvestmentSuggestions(
      settings.birthYear,
      currencyCode: currencyCode.value,
    );
    quickAmounts.assignAll(suggestions);
  }

  @override
  final Rx<InvestmentDirection> direction = InvestmentDirection.contribute.obs;
  @override
  final Rx<CategoryEntity?> selectedCategory = Rx<CategoryEntity?>(null);
  @override
  final RxInt categoryKey = 0.obs;
  final RxList<CategoryEntity> _cachedCategories = <CategoryEntity>[].obs;

  @override
  List<CategoryEntity> get cachedCategories => _cachedCategories;

  @override
  CategoryEntity? getCachedCategoryById(String id) =>
      _cachedCategories.firstWhereOrNull((c) => c.id == id);

  /// Merged list of existing investment assets (`WalletEntity`) and
  /// base investment categories (`CategoryEntity`).
  @override
  final RxList<dynamic> mergedItems = <dynamic>[].obs;
  final RxBool hasLoadingMerged = true.obs;

  /// Drives the asset row in `InvestmentAssetSelector` so the selected asset can
  /// be brought into view.
  @override
  final ScrollController assetRowScrollController = ScrollController();

  @override
  final Rx<String?> selectedInvestmentWalletId = Rx<String?>(null);

  @override
  final RxBool hasAddingNewItem = false.obs;
  final TextEditingController newItemNameController = TextEditingController();
  @override
  final RxString newItemName = ''.obs;

  @override
  void onInit() {
    super.onInit();
    _loadAll();
    final parentController = Get.find<TransactionController>();
    follow(parentController.wallets, (_) {
      _recomputeMergedItems();
    });

    follow(CategorySettingsController.onCategoriesChanged, (_) {
      _loadCategories();
      _recomputeMergedItems();
    });

    // Keep the selected asset card visible when the selection changes (tap,
    // quick entry, direction switch).
    everAll([selectedInvestmentWalletId, selectedCategory], (_) {
      revealSelectedAsset();
    });
    quickEntry.initQuickEntry();
    follow(CurrencyConstants.onCurrencyChanged, (_) => loadSuggestions());
  }

  /// Centers the selected asset card in the asset row.
  Future<void> _loadAll() async {
    hasLoadingMerged.value = true;
    final settings = await getProfileSettings();
    quickEntry.hasVip.value = settings.hasVipAccess;
    await loadSuggestions();
    await _loadCategories();
    await _recomputeMergedItems();
    hasLoadingMerged.value = false;
  }

  Future<void> _loadCategories() async {
    final result = await getCategories();
    result.when((categories) {
      _cachedCategories.assignAll(categories);
    }, (error) {});
  }

  /// Refreshes the list of investment assets.
  /// Only shows existing investment wallets (synchronized with investment_list_page),
  /// not base categories from category_settings_page.
  Future<void> _recomputeMergedItems() async {
    final parentWallets = Get.find<TransactionController>().wallets;

    final assetList = InvestmentAssetList.build(parentWallets, {
      for (final c in _cachedCategories) c.id: c.nameKey,
    });
    final uniqueAssets = assetList.byId;
    final deduped = assetList.items;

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

  void selectInvestmentWallet(WalletEntity wallet) {
    selectedInvestmentWalletId.value = wallet.id;
    hasAddingNewItem.value = false;

    final categories = _cachedCategories.toList();
    CategoryEntity? matched;
    if (wallet.categoryId != null) {
      matched = categories.firstWhereOrNull((c) => c.id == wallet.categoryId);
    }

    if (matched == null) {
      final investmentCats = categories
          .where((c) => c.type == CategoryType.investment)
          .toList();
      if (investmentCats.length == 1) {
        matched = investmentCats.first;
      }
    }

    if (matched != null) selectedCategory.value = matched;
  }

  @override
  void selectInvestmentCategory(CategoryEntity category) {
    selectedCategory.value = category;
    selectedInvestmentWalletId.value = null;
    hasAddingNewItem.value = true;
    newItemName.value = el.tr(category.nameKey);
    newItemNameController.text = newItemName.value;
  }

  @override
  void onClose() {
    newItemNameController.dispose();
    assetRowScrollController.dispose();
    quickEntry.disposeQuickEntry();
    super.onClose();
  }

  void setDirection(InvestmentDirection value) {
    if (direction.value == value) return;
    direction.value = value;
    _recomputeMergedItems();
    if (value == InvestmentDirection.returnProfit) {
      // Logic for return profit: must pick existing asset if available
      if (hasAddingNewItem.value || selectedInvestmentWalletId.value == null) {
        final firstAsset = mergedItems
            .whereType<WalletEntity>()
            .firstWhereOrNull((_) => true);
        if (firstAsset != null) selectInvestmentWallet(firstAsset);
      }
    }
  }

  void setCategory(CategoryEntity category) {
    selectInvestmentCategory(category);
  }

  void selectInvestmentItem(String walletId) {
    final asset = mergedItems.whereType<WalletEntity>().firstWhereOrNull(
      (w) => w.id == walletId,
    );
    if (asset != null) selectInvestmentWallet(asset);
  }

  @override
  void clearCategorySelection() {
    selectedCategory.value = null;
    selectedInvestmentWalletId.value = null;
    hasAddingNewItem.value = false;
  }

  void setNewItemName(String value) {
    newItemName.value = value;
  }

  @override
  String? composeNote() {
    final userNote = super.composeNote();
    final subsegment = direction.value == InvestmentDirection.contribute
        ? el.tr(PrjLocaleKeys.transaction_investment_contribution)
        : el.tr(PrjLocaleKeys.transaction_investment_return);

    if (userNote == null || userNote.isEmpty) return subsegment;
    return '$subsegment · $userNote';
  }

  @override
  Future<void> onReset() async {
    selectedCategory.value = null;
    categoryKey.value++;
    selectedInvestmentWalletId.value = null;
    hasAddingNewItem.value = false;
    newItemName.value = '';
    newItemNameController.clear();
    await _recomputeMergedItems();
    quickEntry.resetQuickEntry();
  }
}
