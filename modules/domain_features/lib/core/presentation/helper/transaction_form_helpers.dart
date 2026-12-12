import 'package:cc_sdk_ui/export_cc_sdk_ui.dart';
import 'package:easy_localization/easy_localization.dart' as el;
import 'package:flutter/material.dart';
import 'package:message/export_message.dart';

import '../../constant/currency_constants.dart';
import '../../currency/money_formatter.dart';
import 'date_wheel_labels.dart';

/// Common helper functions for transaction forms.
/// State-management agnostic - pure functions only.
class TransactionFormHelpers {
  /// Format amount string for display (e.g., "1000000" -> "1.000.000")
  static String formatAmount(
    String amount, {
    String currencyCode = CurrencyConstants.defaultCurrencyCode,
  }) {
    return MoneyFormatter.formatInput(amount, currencyCode: currencyCode);
  }

  /// Picks a date on the month / day (/ year) wheels, from three months back
  /// to today unless a range is given. Returns null when dismissed.
  static Future<DateTime?> pickDate(
    BuildContext context,
    DateTime initialDate, {
    DateTime? firstDate,
    DateTime? lastDate,
    bool hasFutureDates = false,
  }) {
    final now = DateTime.now();
    return CcDateWheelSheet.show(
      context,
      initialDate: initialDate,
      firstDate: firstDate ?? _shiftMonths(now, -3),
      lastDate: lastDate ?? (hasFutureDates ? _shiftMonths(now, 3) : now),
      monthLabelBuilder: DateWheelLabels.month,
      titleBuilder: DateWheelLabels.title,
      confirmLabel: el.tr(PrjLocaleKeys.common_select),
      outOfRangeMessage: el.tr(
        hasFutureDates
            ? PrjLocaleKeys.common_date_outside_picker_range
            : PrjLocaleKeys.common_date_out_of_range,
      ),
      invalidDateMessage: el.tr(PrjLocaleKeys.common_date_invalid),
    );
  }

  static DateTime _shiftMonths(DateTime date, int months) {
    final month = DateTime(date.year, date.month + months);
    final days = DateUtils.getDaysInMonth(month.year, month.month);
    return DateTime(month.year, month.month, date.day.clamp(1, days));
  }

  /// Update date while preserving the time component.
  static DateTime updateDatePreserveTime(DateTime original, DateTime newDate) {
    return DateTime(
      newDate.year,
      newDate.month,
      newDate.day,
      original.hour,
      original.minute,
    );
  }

  /// Compose note from controller, returning null if empty.
  static String? composeNote(TextEditingController controller) {
    final note = controller.text.trim();
    return note.isEmpty ? null : note;
  }

  /// Format amount to short representation (e.g., 1000000 -> "1tr", 50000 -> "50k")
  static String formatShort(
    num amount, {
    bool useFullSuffix = false,
    String? currencyCode,
  }) {
    return formatShortCurrency(
      amount,
      useFullSuffix: useFullSuffix,
      currencyCode: currencyCode,
    );
  }

  /// Format amount to short representation with symbol ($ 100K vs 100K đ)
  static String formatShortWithSymbol(
    num amount, {
    bool useFullSuffix = false,
    String currencyCode = CurrencyConstants.defaultCurrencyCode,
  }) {
    return formatShortCurrencyWithSymbol(
      amount,
      useFullSuffix: useFullSuffix,
      currencyCode: currencyCode,
    );
  }
}
