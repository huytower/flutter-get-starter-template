import 'dart:async';

import 'package:cc_sdk_ui/export_cc_sdk_ui.dart';
import 'package:domain_features/core/contracts/guideline_provider.dart';
import 'package:domain_features/core/domain/entities/transaction_entity.dart';
import 'package:domain_features/features/firestore/guest_login_prompt_service.dart';
import 'package:easy_localization/easy_localization.dart' as el;
import 'package:flutter/material.dart';

import '../../../../core/di/di.dart';
import '../../domain/usecases/create_transaction_usecase.dart';
import '../../domain/usecases/update_transaction_usecase.dart';
import 'expense_category_scroll.dart';
import 'expense_category_selection.dart';
import 'expense_saved_notice.dart';
import 'expense_suggestions.dart';
import 'transaction_form_controller.dart';

/// Saving the expense form (create or edit), then the follow-ups: the notice,
/// the budget threshold check, resetting the form on the card just used.
mixin ExpenseSubmit
    on
        TransactionFormController,
        ExpenseSuggestions,
        ExpenseCategoryScroll,
        ExpenseCategorySelection {
  GuidelineProvider get guidelineProvider;

  final Map<String, DateTime> lastRecordedCatTime = {};
  final Map<String, DateTime> lastRecordedBudgetTime = {};

  @override
  Future<void> submitForm(BuildContext context) async {
    if (hasSubmitting.value || !canSubmit) return;
    hasSubmitting.value = true;

    final categoryId = selectedCategory.value?.id ?? '';
    final categoryLabel = selectedBudget.value != null
        ? selectedBudget.value!.name
        : selectedCategory.value != null
        ? el.tr(selectedCategory.value!.nameKey)
        : '';
    final amount = int.tryParse(amountStr.value) ?? 0;

    final lastCategory = selectedCategory.value;
    final lastBudget = selectedBudget.value;
    final now = DateTime.now();
    if (categoryId.isNotEmpty) lastRecordedCatTime[categoryId] = now;
    if (selectedBudget.value?.id != null) {
      lastRecordedBudgetTime[selectedBudget.value!.id] = now;
    }

    final result = hasEditing
        ? await getIt<UpdateTransactionUseCase>().call(
            UpdateTransactionParams(
              original: editingTransaction!,
              amount: amount,
              categoryId: categoryId,
              categoryLabel: categoryLabel,
              categoryIconCode: selectedCategory.value?.iconCode,
              categoryIconFamily: selectedCategory.value?.iconFamily,
              budgetId: selectedBudget.value?.id,
              walletId: selectedWalletId.value ?? '',
              note: composeNote(),
              date: date.value,
            ),
          )
        : await getIt<CreateTransactionUseCase>().call(
            CreateTransactionParams(
              type: TransactionType.expense,
              amount: amount,
              categoryId: categoryId,
              categoryLabel: categoryLabel,
              categoryIconCode: selectedCategory.value?.iconCode,
              categoryIconFamily: selectedCategory.value?.iconFamily,
              budgetId: selectedBudget.value?.id,
              walletId: selectedWalletId.value ?? '',
              note: composeNote(),
              date: date.value,
              lat: currentLat,
              lng: currentLng,
            ),
          );
    hasSubmitting.value = false;

    result.when(
      (_) async {
        if (!await ExpenseSavedNotice.show(
          context,
          categoryId: categoryId,
          amount: amount,
          hasEditing: hasEditing,
        )) {
          return;
        }
        if (hasEditing) {
          onEditSaved?.call();
        } else {
          await resetForm();
          if (lastBudget != null) {
            setBudget(lastBudget);
          } else if (lastCategory != null) {
            setCategory(lastCategory);
          }
          // Reset scroll to start since the selected item is now at index 0
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (categoryScrollController.hasClients &&
                categoryScrollController.positions.isNotEmpty) {
              categoryScrollController.jumpTo(0);
            }
          });
        }
        await refreshParent();
        // Guideline: first_transaction completed
        guidelineProvider.completeTask('first_transaction');
        if (!hasEditing && context.mounted) {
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
