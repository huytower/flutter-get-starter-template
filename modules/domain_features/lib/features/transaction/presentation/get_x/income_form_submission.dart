part of 'income_form_controller.dart';

extension _IncomeFormSubmission on IncomeFormController {
  Future<void> _performSubmitForm(BuildContext context) async {
    if (hasSubmitting.value || !canSubmit) return;
    hasSubmitting.value = true;

    final categoryId = selectedCategory.value?.id ?? '';
    final categoryLabel = selectedCategory.value != null
        ? el.tr(selectedCategory.value!.nameKey)
        : '';
    final amount = int.tryParse(amountStr.value) ?? 0;

    final lastCategory = selectedCategory.value;
    if (categoryId.isNotEmpty)
      _lastRecordedCatTime[categoryId] = DateTime.now();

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
