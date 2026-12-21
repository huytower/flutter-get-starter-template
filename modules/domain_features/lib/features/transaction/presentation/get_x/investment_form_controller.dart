import 'dart:async';

import 'package:cc_sdk/export_cc_sdk.dart' hide getIt;
import 'package:cc_sdk_ui/export_cc_sdk_ui.dart';
import 'package:collection/collection.dart' hide IterableFirstOrNull;
import 'package:domain_features/core/contracts/guideline_provider.dart';
import 'package:domain_features/core/domain/entities/wallet_entity.dart';
import 'package:domain_features/core/presentation/helper/asset_card_metrics.dart';
import 'package:domain_features/features/category/export_category.dart';
import 'package:domain_features/features/firestore/guest_login_prompt_service.dart';
import 'package:easy_localization/easy_localization.dart' as el;
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:injectable/injectable.dart';
import 'package:message/export_message.dart';

import '../../../../core/budget/budget_name_helper.dart';
import '../../../../core/constant/currency_constants.dart';
import '../../../../core/constant/money_constants.dart';
import '../../../../core/currency/money_formatter.dart';
import '../../../../core/di/di.dart';
import '../../../../core/quick_entry/quick_entry_intent.dart';
import '../../../../core/quick_entry/quick_entry_intent_util.dart';
import '../../../profile/domain/usecases/get_profile_settings_usecase.dart';
import '../../domain/entities/investment_direction.dart';
import '../../domain/usecases/create_investment_transaction_usecase.dart';
import 'quick_entry_handler.dart';
import 'quick_entry_session.dart';
import 'transaction_controller.dart';
import 'transaction_form_controller.dart';

part 'investment_asset_loading.dart';
part 'investment_form_submission.dart';
part 'investment_selection_actions.dart';

@injectable
class InvestmentFormController extends TransactionFormController {
  InvestmentFormController(
    this._getCategories,
    this._getProfileSettings,
    this._createInvestmentTransaction,
    this._guidelineProvider,
    this.quickEntryHandler,
  );

  final QuickEntryHandler quickEntryHandler;

  @override
  late final QuickEntrySession quickEntry = QuickEntrySession(
    this,
    quickEntryHandler,
  );

  final GuidelineProvider _guidelineProvider;

  final GetCategoriesUseCase _getCategories;
  final GetProfileSettingsUseCase _getProfileSettings;
  final CreateInvestmentTransactionUseCase _createInvestmentTransaction;

  @override
  String get quickEntryCategoryType => CategoryType.investment;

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
    final category = _cachedCategories.firstWhereOrNull(
      (c) => c.id == categoryId,
    );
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

  @override
  final Rx<String?> pendingPrefillCategoryId = Rx<String?>(null);

  final RxList<int> quickAmounts = RxList<int>(
    MoneyConstants.budgetQuickAmounts,
  );

  @override
  void onTabActivated() {
    loadSuggestions();
  }

  @override
  void clearFeatureStateForAccount() {
    selectedCategory.value = null;
    selectedInvestmentWalletId.value = null;
    mergedItems.clear();
    _cachedCategories.clear();
    newItemName.value = '';
    newItemNameController.clear();
    hasAddingNewItem.value = false;
    pendingPrefillCategoryId.value = null;
  }

  final Rx<InvestmentDirection> direction = InvestmentDirection.contribute.obs;
  final Rx<CategoryEntity?> selectedCategory = Rx<CategoryEntity?>(null);
  @override
  final RxInt categoryKey = 0.obs;
  final RxList<CategoryEntity> _cachedCategories = <CategoryEntity>[].obs;

  /// Merged list of existing investment assets (`WalletEntity`) and
  /// base investment categories (`CategoryEntity`).
  final RxList<dynamic> mergedItems = <dynamic>[].obs;
  final RxBool hasLoadingMerged = true.obs;

  /// Drives the asset row in `InvestmentAssetSelector` so the selected asset can
  /// be brought into view.
  final ScrollController assetRowScrollController = ScrollController();

  final Rx<String?> selectedInvestmentWalletId = Rx<String?>(null);

  final RxBool hasAddingNewItem = false.obs;
  final TextEditingController newItemNameController = TextEditingController();
  final RxString newItemName = ''.obs;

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

  @override
  bool get canSubmit {
    final amount = amountStr.value;
    final walletId = selectedWalletId.value;
    final adding = hasAddingNewItem.value;
    final invWalletId = selectedInvestmentWalletId.value;
    final category = selectedCategory.value;
    final wallet = mergedItems.whereType<WalletEntity>().firstWhereOrNull(
      (w) => w.id == invWalletId,
    );

    if (amount == '0' || amount.isEmpty) {
      return false;
    }
    if (walletId == null) {
      return false;
    }
    if (adding) {
      final ok = category != null && newItemName.value.trim().isNotEmpty;
      return ok;
    }
    if (invWalletId == null) {
      return false;
    }
    if (category != null) {
      return true;
    }
    if (wallet?.categoryId != null) {
      return true;
    }
    final investmentCats = _cachedCategories
        .where((c) => c.type == CategoryType.investment)
        .toList();
    final singleCat = investmentCats.length == 1;
    return singleCat;
  }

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
      _revealSelectedAsset();
    });
    quickEntry.initQuickEntry();
    follow(CurrencyConstants.onCurrencyChanged, (_) => loadSuggestions());
  }

  @override
  void onClose() {
    newItemNameController.dispose();
    assetRowScrollController.dispose();
    quickEntry.disposeQuickEntry();
    super.onClose();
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
  Future<void> submitForm(BuildContext context) => _performSubmitForm(context);
  Future<void> loadSuggestions() => _performLoadSuggestions();
  @override
  Future<void> onReset() => _performOnReset();
  void selectInvestmentWallet(WalletEntity wallet) =>
      _performSelectInvestmentWallet(wallet);
  @override
  void selectInvestmentCategory(CategoryEntity category) =>
      _performSelectInvestmentCategory(category);
  void setDirection(InvestmentDirection value) => _performSetDirection(value);
  void setCategory(CategoryEntity category) => _performSetCategory(category);
  void selectInvestmentItem(String walletId) =>
      _performSelectInvestmentItem(walletId);
  @override
  void clearCategorySelection() => _performClearCategorySelection();
  void setNewItemName(String value) => _performSetNewItemName(value);
}
