import 'package:cc_sdk/export_cc_sdk.dart' hide getIt;
import 'package:message/export_message.dart';

import '../../../../core/quick_entry/quick_entry_parser_helper.dart';
import '../../domain/entities/smart_entry_input.dart';
import '../../domain/usecases/parse_smart_entry_usecase.dart';
import 'quick_entry_parser.dart';

/// What the cloud smart entry returned: the parsed rows, or the message key
/// explaining why there are none.
typedef QuickEntryCloudResult = ({
  List<ParsedTransactionEntity> rows,
  String? errorKey,
});

/// Calls the smart-entry parser and turns its failure reasons into message keys.
class QuickEntryCloudRunner {
  const QuickEntryCloudRunner._();

  static Future<QuickEntryCloudResult> run(
    QuickEntryParser parser, {
    required SmartEntryInput input,
    required ParsedTransactionEntity local,
    required List<String> categoryTypes,
    required List<String>? groupIds,
    required int maxTransactions,
    String? languageCode,
  }) async {
    final result = await parser.parseSmart(
      input: input,
      categoryTypes: categoryTypes,
      groupIds: groupIds,
      languageCode: languageCode,
      maxTransactions: maxTransactions,
      localResult: local,
    );
    final failure = result.tryGetError();
    if (failure != null) {
      '[AI_PARSING] [GEMINI] ❌ Smart entry failed | ${failure.message}'.Log(
        'QuickEntrySession',
      );
    }
    return (
      rows: result.tryGetSuccess() ?? const [],
      errorKey: switch (failure?.message) {
        ParseSmartEntryUseCase.geminiDisabledReason =>
          PrjLocaleKeys.report_ai_advice_gemini_disabled,
        ParseSmartEntryUseCase.deviceNotGenuineReason =>
          PrjLocaleKeys.quick_entry_device_not_genuine,
        ParseSmartEntryUseCase.dailyLimitReachedReason =>
          PrjLocaleKeys.quick_entry_daily_limit_reached,
        _ => null,
      },
    );
  }
}
