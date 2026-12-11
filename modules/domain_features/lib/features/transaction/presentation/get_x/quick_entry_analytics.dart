import 'dart:async';

import 'package:cc_sdk/export_cc_sdk.dart';
import 'package:cc_sdk_data/export_cc_sdk_data.dart';
import 'package:injectable/injectable.dart';
import 'package:intl/intl.dart';

import '../../../../core/constant/currency_constants.dart';
import '../../domain/entities/smart_entry_input.dart';

/// Analytics for AI quick entry, one place for its event names, so the
/// rollout to new regions can be followed per language and currency.
///
/// Events (Firebase Analytics):
/// - `ai_quick_entry_parse` — one cloud AI parse: `source` (text / image /
///   images), `outcome` (success / empty / the failure reason such as
///   `daily_limit_reached`, `cloud_disabled`), `rows`, `language`,
///   `currency`.
/// - `ai_quick_entry_voice` — a dictation attempt: `outcome` (started /
///   permission_denied / unavailable).
@injectable
class QuickEntryAnalytics {
  QuickEntryAnalytics(this._analytics);

  final CcAnalytics _analytics;

  static const parseEvent = 'ai_quick_entry_parse';
  static const voiceEvent = 'ai_quick_entry_voice';

  void logParse(
    SmartEntryInput input, {
    required int rows,
    CcFailure? failure,
  }) {
    _log(parseEvent, {
      'source': switch (input) {
        SmartEntryTextInput() => 'text',
        SmartEntryImagesInput(:final images) =>
          images.length > 1 ? 'images' : 'image',
      },
      'outcome': failure?.message ?? (rows == 0 ? 'empty' : 'success'),
      'rows': rows,
    });
  }

  void logVoice({required String outcome}) {
    _log(voiceEvent, {'outcome': outcome});
  }

  void _log(String name, Map<String, Object> parameters) {
    unawaited(
      _analytics.logEvent(
        name: name,
        parameters: {
          ...parameters,
          'language': Intl.getCurrentLocale().split('_').first,
          'currency': CurrencyConstants.currentPrimaryCurrency,
        },
      ),
    );
  }
}
