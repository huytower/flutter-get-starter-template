import 'package:domain_features/core/contracts/user_level_provider.dart';
import 'package:domain_features/core/domain/entities/transaction_entity.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:message/export_message.dart';

import '../../../../core/di/di.dart';
import '../../domain/usecases/get_monthly_recurring_match_usecase.dart';
import 'smart_suggestion.dart';
import 'suggestion_prefill_mixin.dart';
import 'transaction_form_controller.dart';

/// The income form's smart suggestion: last month's matching income, offered
/// when the user level allows AI smart entry.
mixin IncomeSuggestions on TransactionFormController, SuggestionPrefillMixin {
  final Rx<TransactionEntity?> billMatchSuggestion = Rx<TransactionEntity?>(
    null,
  );

  bool _monthlySuggestionLoaded = false;

  Future<void> refreshMonthlySuggestion() async {
    if (_monthlySuggestionLoaded) return;
    if (!getIt<UserLevelProvider>().status.canUseAiSmartEntry) return;
    _monthlySuggestionLoaded = true;

    final result = await getIt<GetMonthlyRecurringMatchUseCase>().call(
      type: TransactionType.income,
    );
    billMatchSuggestion.value = result.tryGetSuccess();
  }

  Future<void> applyBillMatch(TransactionEntity match) async {
    await prefillFromTransaction(match);
    billMatchSuggestion.value = null;
  }

  void dismissBillMatch() {
    billMatchSuggestion.value = null;
  }

  SmartSuggestion? get activeSuggestion {
    final billMatch = billMatchSuggestion.value;
    if (billMatch == null) return null;
    return SmartSuggestion(
      match: billMatch,
      icon: Icons.event_repeat,
      hintKey: PrjLocaleKeys.transaction_monthly_income_match_hint,
    );
  }

  String get suggestionCurrencyCode => currencyCode.value;

  Future<void> applyActiveSuggestion() async {
    final billMatch = billMatchSuggestion.value;
    if (billMatch != null) await applyBillMatch(billMatch);
  }

  void dismissActiveSuggestion() => dismissBillMatch();
}
