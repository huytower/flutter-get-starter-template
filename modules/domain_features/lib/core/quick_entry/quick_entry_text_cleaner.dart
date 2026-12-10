import 'package:cc_sdk/export_cc_sdk.dart';
import 'package:phone_numbers_parser/phone_numbers_parser.dart';

import 'quick_entry_locale_access.dart';

/// Matches common Vietnamese invoice/serial number prefixes followed by digits.
RegExp get invoiceNumberPattern =>
    quickEntryLocalePack.regex.invoiceNumberPattern;

/// Strips Vietnamese phone numbers from [text].
/// Optimized for "0..." and "+84..." patterns.
String stripPhoneNumbers(String text) {
  var result = text;
  final phoneRegex = quickEntryLocalePack.regex.phoneRegex;
  final matches = phoneRegex.allMatches(text);

  for (final match in matches) {
    final potential = match.group(0)!;
    try {
      final parsed = PhoneNumber.parse(potential, callerCountry: IsoCode.VN);
      if (parsed.isValid(type: PhoneNumberType.mobile)) {
        '[AI_PARSING] [LOCAL] 🚫 Phone number stripped | "$potential"'.Log(
          'QuickEntryParserHelper',
        );
        result = result.replaceFirst(potential, ' ');
      }
    } catch (_) {
      // Not a valid phone number, keep it.
    }
  }
  return result;
}

/// Strips invoice/serial numbers from [text].
String stripInvoiceNumbers(String text) {
  return text.replaceAllMapped(invoiceNumberPattern, (match) {
    final stripped = match.group(0)!;
    '[AI_PARSING] [LOCAL] 🚫 Serial/invoice number stripped | "$stripped"'.Log(
      'QuickEntryParserHelper',
    );
    return ' ';
  });
}
