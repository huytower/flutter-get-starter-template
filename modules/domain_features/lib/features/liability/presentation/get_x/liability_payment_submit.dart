import 'package:cc_sdk/export_cc_sdk.dart' hide getIt;
import 'package:cc_sdk_ui/export_cc_sdk_ui.dart';
import 'package:domain_features/core/contracts/guideline_provider.dart';
import 'package:easy_localization/easy_localization.dart' as el;
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:message/export_message.dart';

import '../../../../core/currency/money_formatter.dart';
import '../../../../core/di/di.dart';
import '../../../profile/domain/usecases/get_profile_settings_usecase.dart';
import '../../domain/usecases/record_liability_payment_usecase.dart';
import 'liability_base_form_controller.dart';

/// Saving the borrow / lend form: records the payment, then confirms, syncs
/// the reminders and resets the form. Identical for both directions, which
/// differ only in the data they feed it.
mixin LiabilityPaymentSubmit on LiabilityBaseFormController {
  @override
  Future<void> submitForm(BuildContext context) async {
    if (hasSubmitting.value || !canSubmit) return;
    hasSubmitting.value = true;

    final liability = mergedItems
        .firstWhereOrNull((b) => b.liability.id == selectedLiabilityId.value)
        ?.liability;
    if (liability == null) {
      hasSubmitting.value = false;
      return;
    }

    final params = RecordLiabilityPaymentParams(
      liabilityId: liability.id,
      hasSettlement: action.value == LiabilityDirectionForm.decrease,
      walletId: selectedWalletId.value ?? '',
      amount: int.tryParse(amountStr.value) ?? 0,
      note: composeNote(),
      date: date.value,
      listedLiability: liability,
      outstandingBalance: selectedBalance?.outstandingBalance,
      schedule: buildSchedule(),
    );

    final result = await getIt<RecordLiabilityPaymentUseCase>().call(params);
    hasSubmitting.value = false;

    result.when(
      (updatedLiability) async {
        final settings = await getIt<GetProfileSettingsUseCase>().call();
        final amount = int.tryParse(amountStr.value) ?? 0;
        final savedAmount = MoneyFormatter.formatWithSymbol(
          amount,
          currencyCode: settings.currencyCode,
        );
        if (!context.mounted) return;
        CcSnackBarHelper.showSuccessSnackBar(
          context: context,
          message: el.tr(
            PrjLocaleKeys.transaction_liability_payment_saved,
            namedArgs: {'amount': savedAmount},
          ),
        );
        await reminderSync.syncAll();
        await resetForm();
        await refreshParent();

        if (getIt<GuidelineProvider>().hasAvailable) {
          getIt<GuidelineProvider>().completeTask('liability');
        }
      },
      (error) {
        '[LIABILITY] ❌ Submit failed | liabilityId=${liability.id} | action=${action.value.name} | ${error.message}'
            .Log(runtimeType.toString());
        CcSnackBarHelper.showErrorSnackBar(
          context: context,
          message: el.tr(error.message),
        );
      },
    );
  }
}
