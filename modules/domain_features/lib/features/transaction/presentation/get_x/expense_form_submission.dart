part of 'expense_form_controller.dart';

extension _ExpenseFormSubmission on ExpenseFormController {
  Future<void> _doSubmitForm(BuildContext context) async {
    if (hasSubmitting.value || !canSubmit) return;
    hasSubmitting.value = true;

    final revision = accountRevision;
    final position = _currentPosition;
    final hasLocation =
        !hasEditing &&
        _canUseLocation &&
        AreaLocationPolicy.hasUsablePosition(position, DateTime.now()) &&
        await _locationAccess.hasPermission();
    if (revision != accountRevision || isClosed) return;
    final savedPosition =
        hasLocation &&
            _canUseLocation &&
            identical(position, _currentPosition) &&
            AreaLocationPolicy.hasUsablePosition(position, DateTime.now())
        ? position
        : null;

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
    if (categoryId.isNotEmpty) _lastRecordedCatTime[categoryId] = now;
    if (selectedBudget.value?.id != null) {
      _lastRecordedBudgetTime[selectedBudget.value!.id] = now;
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
              lat: savedPosition?.latitude,
              lng: savedPosition?.longitude,
            ),
          );
    hasSubmitting.value = false;

    result.when(
      (_) async {
        final settings = await getIt<GetProfileSettingsUseCase>().call();
        final savedAmount = MoneyFormatter.formatWithSymbol(
          amount,
          currencyCode: settings.currencyCode,
        );

        BudgetOverLimitEntity? overLimit;
        if (categoryId.isNotEmpty) {
          final overResult = await getIt<GetBudgetOverLimitCountUseCase>().call(
            categoryId,
          );
          overLimit = overResult.tryGetSuccess();
        }

        if (categoryId.isNotEmpty && !hasEditing) {
          getIt<CheckBudgetThresholdUseCase>().call(
            categoryId: categoryId,
            transactionAmount: amount,
          );
        }
        if (!context.mounted) return;

        if (overLimit != null) {
          CcSnackBarHelper.showSnackBar(
            context: context,
            message: el.tr(
              PrjLocaleKeys.budget_over_limit_count,
              namedArgs: {
                'name': overLimit.budgetName,
                'count': '${overLimit.count}',
              },
            ),
            textColor: budgetOverLimitColor(overLimit.count, context),
          );
        } else {
          CcSnackBarHelper.showSuccessSnackBar(
            context: context,
            message: el.tr(
              hasEditing
                  ? PrjLocaleKeys.transaction_expense_updated
                  : PrjLocaleKeys.transaction_expense_saved,
              namedArgs: {'amount': savedAmount},
            ),
          );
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
        _guidelineProvider.completeTask('first_transaction');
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
