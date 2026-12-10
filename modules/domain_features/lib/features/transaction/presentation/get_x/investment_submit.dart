import 'dart:async';

import 'package:cc_sdk_ui/export_cc_sdk_ui.dart';
import 'package:collection/collection.dart' hide IterableFirstOrNull;
import 'package:domain_features/core/contracts/guideline_provider.dart';
import 'package:domain_features/core/domain/entities/wallet_entity.dart';
import 'package:domain_features/features/category/export_category.dart';
import 'package:domain_features/features/firestore/guest_login_prompt_service.dart';
import 'package:easy_localization/easy_localization.dart' as el;
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:message/export_message.dart';

import '../../../../core/currency/money_formatter.dart';
import '../../../../core/di/di.dart';
import '../../../profile/domain/usecases/get_profile_settings_usecase.dart';
import '../../domain/entities/investment_direction.dart';
import '../../domain/usecases/create_investment_transaction_usecase.dart';
import 'transaction_controller.dart';
import 'transaction_form_controller.dart';

/// Saving the investment form: records the contribution or return, updates
/// the position shown in the wallet list, then confirms and resets the form.
mixin InvestmentSubmit on TransactionFormController {
  GuidelineProvider get guidelineProvider;
  GetProfileSettingsUseCase get getProfileSettings;
  CreateInvestmentTransactionUseCase get createInvestmentTransaction;
  Rx<InvestmentDirection> get direction;
  Rx<CategoryEntity?> get selectedCategory;
  RxList<dynamic> get mergedItems;
  Rx<String?> get selectedInvestmentWalletId;
  RxBool get hasAddingNewItem;
  RxString get newItemName;
  GetCategoriesUseCase get getCategories;
  void selectInvestmentWallet(WalletEntity wallet);
  List<CategoryEntity> get cachedCategories;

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
    final investmentCats = cachedCategories
        .where((c) => c.type == CategoryType.investment)
        .toList();
    final singleCat = investmentCats.length == 1;
    return singleCat;
  }

  @override
  Future<void> submitForm(BuildContext context) async {
    if (hasSubmitting.value || !canSubmit) {
      return;
    }
    hasSubmitting.value = true;

    CategoryEntity? category = selectedCategory.value;
    if (category == null && selectedInvestmentWalletId.value != null) {
      final wallet = mergedItems.whereType<WalletEntity>().firstWhereOrNull(
        (w) => w.id == selectedInvestmentWalletId.value,
      );
      if (wallet != null && wallet.categoryId != null) {
        final catResult = await getCategories();
        category = catResult.tryGetSuccess()?.firstWhereOrNull(
          (c) => c.id == wallet.categoryId,
        );
      }
    }

    if (category == null) {
      hasSubmitting.value = false;
      if (context.mounted) {
        CcSnackBarHelper.showErrorSnackBar(
          context: context,
          message: el.tr(
            PrjLocaleKeys.transaction_validation_category_required,
          ),
        );
      }
      return;
    }

    final params = CreateInvestmentTransactionParams(
      direction: direction.value,
      liquidWalletId: selectedWalletId.value,
      investmentWalletId: hasAddingNewItem.value
          ? null
          : selectedInvestmentWalletId.value,
      newItemName: hasAddingNewItem.value ? newItemName.value.trim() : null,
      categoryId: category.id,
      categoryLabel: el.tr(category.nameKey),
      categoryIconCode: category.iconCode,
      categoryIconFamily: category.iconFamily,
      amount: int.tryParse(amountStr.value) ?? 0,
      note: composeNote(),
      date: date.value,
    );

    final result = await createInvestmentTransaction.call(params);
    hasSubmitting.value = false;

    result.when(
      (investmentWallet) async {
        final parentController = Get.find<TransactionController>();
        final now = DateTime.now();
        final updatedWallet = investmentWallet.copyWith(updatedAt: now);

        final idx = parentController.wallets.indexWhere(
          (w) => w.id == updatedWallet.id,
        );
        if (idx >= 0) {
          parentController.wallets[idx] = updatedWallet;
        } else {
          parentController.wallets.add(updatedWallet);
        }

        final settings = await getProfileSettings();
        final amount = int.tryParse(amountStr.value) ?? 0;
        final savedAmount = MoneyFormatter.formatWithSymbol(
          amount,
          currencyCode: settings.currencyCode,
        );
        if (!context.mounted) return;
        CcSnackBarHelper.showSuccessSnackBar(
          context: context,
          message: el.tr(
            PrjLocaleKeys.transaction_investment_saved,
            namedArgs: {'amount': savedAmount},
          ),
        );

        await resetForm();
        selectInvestmentWallet(updatedWallet);
        await refreshParent();

        // Complete the investment guideline task
        if (guidelineProvider.hasAvailable) {
          guidelineProvider.completeTask('investment');
        }
        if (context.mounted) {
          unawaited(getIt<GuestLoginPromptService>().maybeShow(context));
        }
      },
      (error) => CcSnackBarHelper.showErrorSnackBar(
        context: context,
        message: el.tr(error.message),
      ),
    );
  }
}
