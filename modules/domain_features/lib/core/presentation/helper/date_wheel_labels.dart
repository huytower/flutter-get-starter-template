import 'package:easy_localization/easy_localization.dart' as el;
import 'package:message/export_message.dart';

/// The texts of the date wheel sheet in the app's language.
abstract final class DateWheelLabels {
  /// "Th 11", "Nov", "11月": the short name of [month] (1–12).
  static String month(int month) {
    final names = el.tr(PrjLocaleKeys.common_month_short_names).split('|');
    return names.length == DateTime.monthsPerYear ? names[month - 1] : '$month';
  }

  /// "30 tháng 11, 2026", "Nov 30, 2026": the header over the wheels.
  static String title(DateTime date) => el.tr(
    PrjLocaleKeys.common_date_long,
    namedArgs: {
      'day': '${date.day}',
      'month': '${date.month}',
      'monthName': month(date.month),
      'year': '${date.year}',
    },
  );
}
