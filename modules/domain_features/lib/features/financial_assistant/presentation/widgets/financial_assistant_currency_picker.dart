import 'package:cc_sdk_ui/export_cc_sdk_ui.dart';
import 'package:easy_localization/easy_localization.dart' as el;
import 'package:flutter/material.dart';
import 'package:message/export_message.dart';

import '../../../../core/constant/currency_catalog.dart';

/// Selects the draft currency using the same picker frame as profile currency settings.
class FinancialAssistantCurrencyPicker {
  const FinancialAssistantCurrencyPicker._();

  static Future<String?> show(BuildContext context) =>
      CcAdaptiveBottomSheet.show<String>(
        context: context,
        builder: (context) => CcPickerSheetFrame(
          title: el.tr(PrjLocaleKeys.profile_currency),
          icon: Icons.attach_money_rounded,
          body: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (final currency in CurrencyCatalog.definitions)
                ListTile(
                  leading: Text(
                    currency.symbol,
                    style: context.ccTextTheme.titleMedium,
                  ),
                  title: Text(
                    el.tr(currency.nameKey),
                    style: context.ccTextTheme.bodyMedium,
                  ),
                  trailing: Text(
                    currency.code,
                    style: context.ccTextTheme.labelMedium,
                  ),
                  onTap: () => Navigator.of(context).pop(currency.code),
                ),
            ],
          ),
        ),
      );
}
