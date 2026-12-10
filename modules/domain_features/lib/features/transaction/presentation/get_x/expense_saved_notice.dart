import 'package:cc_sdk_ui/export_cc_sdk_ui.dart';
import 'package:domain_features/features/budget_limit/export_budget_limit.dart';
import 'package:easy_localization/easy_localization.dart' as el;
import 'package:flutter/material.dart';
import 'package:message/export_message.dart';

import '../../../../core/currency/money_formatter.dart';
import '../../../../core/di/di.dart';
import '../../../../core/presentation/helper/budget_over_limit_helper.dart';
import '../../../notification/domain/usecases/check_budget_threshold_usecase.dart';
import '../../../profile/domain/usecases/get_profile_settings_usecase.dart';

/// What the user is told after an expense is saved: the budget-over-limit
/// warning if the category's budget is exceeded, otherwise the saved amount.
class ExpenseSavedNotice {
  const ExpenseSavedNotice._();

  /// Shows the notice. Returns false when [context] went away meanwhile, in
  /// which case the caller must stop.
  static Future<bool> show(
    BuildContext context, {
    required String categoryId,
    required int amount,
    required bool hasEditing,
  }) async {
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
    if (!context.mounted) return false;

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
    return true;
  }
}
