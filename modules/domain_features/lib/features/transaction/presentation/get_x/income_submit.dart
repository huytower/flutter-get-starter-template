import 'dart:async';

import 'package:cc_sdk_ui/export_cc_sdk_ui.dart';
import 'package:domain_features/core/domain/entities/transaction_entity.dart';
import 'package:domain_features/features/category/export_category.dart';
import 'package:domain_features/features/firestore/guest_login_prompt_service.dart';
import 'package:easy_localization/easy_localization.dart' as el;
import 'package:flutter/material.dart';
import 'package:message/export_message.dart';

import '../../../../core/currency/money_formatter.dart';
import '../../../../core/di/di.dart';
import '../../../profile/domain/usecases/get_profile_settings_usecase.dart';
import '../../domain/usecases/create_transaction_usecase.dart';
import '../../domain/usecases/update_transaction_usecase.dart';
import 'income_category_scroll.dart';
import 'transaction_form_controller.dart';

/// Saving the income form (create or edit), then the notice and resetting the
/// form on the category just used.
mixin IncomeSubmit on TransactionFormController, IncomeCategoryScroll {
  void setCategory(CategoryEntity category);

  final Map<String, DateTime> lastRecordedCatTime = {};

  @override
  Future<void> submitForm(BuildContext context) async {
    if (hasSubmitting.value || !canSubmit) return;
    hasSubmitting.value = true;

    final categoryId = selectedCategory.value?.id ?? '';
    final categoryLabel = selectedCategory.value != null
        ? el.tr(selectedCategory.value!.nameKey)
        : '';
    final amount = int.tryParse(amountStr.value) ?? 0;

    final lastCategory = selectedCategory.value;
    if (categoryId.isNotEmpty) lastRecordedCatTime[categoryId] = DateTime.now();

    final result = hasEditing
        ? await getIt<UpdateTransactionUseCase>().call(
            UpdateTransactionParams(
              original: editingTransaction!,
              amount: amount,
              categoryId: categoryId,
              categoryLabel: categoryLabel,
              categoryIconCode: selectedCategory.value?.iconCode,
              categoryIconFamily: selectedCategory.value?.iconFamily,
              walletId: selectedWalletId.value ?? '',
              note: composeNote(),
              date: date.value,
            ),
          )
        : await getIt<CreateTransactionUseCase>().call(
            CreateTransactionParams(
              type: TransactionType.income,
              amount: amount,
              categoryId: categoryId,
              categoryLabel: categoryLabel,
              categoryIconCode: selectedCategory.value?.iconCode,
              categoryIconFamily: selectedCategory.value?.iconFamily,
              walletId: selectedWalletId.value ?? '',
              note: composeNote(),
              date: date.value,
            ),
          );
    final settings = await getIt<GetProfileSettingsUseCase>().call();
    hasSubmitting.value = false;
    if (!context.mounted) return;

    final savedAmount = MoneyFormatter.formatWithSymbol(
      amount,
      currencyCode: settings.currencyCode,
    );
    final messageText = el.tr(
      hasEditing
          ? PrjLocaleKeys.transaction_income_updated
          : PrjLocaleKeys.transaction_income_saved,
      namedArgs: {'amount': savedAmount},
    );

    result.when(
      (_) async {
        if (context.mounted) {
          CcSnackBarHelper.showSuccessSnackBar(
            context: context,
            message: messageText,
          );
        }
        if (hasEditing) {
          onEditSaved?.call();
        } else {
          await resetForm();
          if (lastCategory != null) {
            setCategory(lastCategory);
            // Reset scroll to start since the category is now at index 0
            WidgetsBinding.instance.addPostFrameCallback((_) {
              if (categoryScrollController.hasClients &&
                  categoryScrollController.positions.isNotEmpty) {
                categoryScrollController.jumpTo(0);
              }
            });
          }
        }
        await refreshParent();
        if (!hasEditing && context.mounted) {
          unawaited(getIt<GuestLoginPromptService>().maybeShow(context));
        }
      },
      (error) {
        if (context.mounted) {
          CcSnackBarHelper.showErrorSnackBar(
            context: context,
            message: el.tr(error.message),
          );
        }
      },
    );
  }
}
