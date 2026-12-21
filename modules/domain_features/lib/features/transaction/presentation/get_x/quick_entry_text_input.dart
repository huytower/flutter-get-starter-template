import 'package:cc_sdk/export_cc_sdk.dart';
import 'package:easy_localization/easy_localization.dart' as el;
import 'package:flutter/material.dart';
import 'package:message/export_message.dart';

import '../../../../core/quick_entry/quick_entry_parser_helper.dart';
import '../../domain/entities/smart_entry_input.dart';
import 'quick_entry_intent_router.dart';
import 'quick_entry_session.dart';
import 'transaction_form_controller.dart';

/// Typed or dictated quick entry: on submit, reads the text on-device, then
/// with the cloud AI when allowed, and hands the result to
/// [QuickEntrySession.deliverQuickEntryRows]. Owned by a [QuickEntrySession].
class QuickEntryTextInput {
  QuickEntryTextInput(this._session);

  final QuickEntrySession _session;

  /// Editing the entry clears the message left by the previous one.
  void onTextChanged() {
    if (_session.hasListeningQuickEntry.value) return;
    _session.quickEntryErrorKey.value = null;
  }

  /// Explicit "done" trigger (submit / finished voice dictation) — the only
  /// path that calls Gemini, so a network call never fires while someone
  /// is still mid-typing.
  Future<void> submitQuickEntry(BuildContext context) async {
    if (!_session.handler.parser.canUseAiSmartEntry) return;
    // Guards a fast double-submit from firing two concurrent cloud calls.
    if (_session.hasParsingQuickEntry.value) return;
    final text = _session.quickEntryController.text.trim();
    if (text.isEmpty) return;
    final languageCode = el.EasyLocalization.of(context)?.locale.languageCode;

    '[AI_PARSING] 🚀 Submitting quick entry | length=${text.length}'.Log(
      'QuickEntryTextInput',
    );
    // Locked from here: the checks below read storage and the remote policy.
    _session.quickEntryErrorKey.value = null;
    _session.hasParsingQuickEntry.value = true;
    final (isCurrentGeneration, resetParsingIfCurrent) = _session
        .trackQuickEntryGeneration();

    final prefs = _session.handler.parser.aiPreferences;
    final cloudAllowed =
        await prefs.hasGeminiEnabled() &&
        await prefs.hasCloudEnabled() &&
        await prefs.hasUnderDailyLimit();
    if (!isCurrentGeneration() || !context.mounted) return;

    // Text that belongs to another tab moves there, and is submitted there.
    final intent = _session.handler.parser.detectIntent(text);
    final form = _session.host;
    if (intent != null &&
        form is TransactionFormController &&
        QuickEntryIntentRouter.routeOrApply(
          from: form,
          intent: intent,
          text: text,
          afterHandOff: (target) => target.quickEntry.submitQuickEntry(context),
        )) {
      resetParsingIfCurrent();
      return;
    }

    final local = await _session.handler.parser.parseLocally(
      text,
      categoryType: _session.host.quickEntryCategoryType,
      groupIds: _session.host.quickEntryCategoryGroupIds,
    );
    if (!isCurrentGeneration()) return;
    '[AI_PARSING] [LOCAL] 📍 Local result | cloudAllowed=$cloudAllowed | hasAmount=${(local.amount ?? 0) > 0} category=${local.categoryId}'
        .Log('QuickEntryTextInput');
    final hasLocalAmount = (local.amount ?? 0) > 0;

    var rows = const <ParsedTransactionEntity>[];
    // Without the cloud, an empty local result still asks the use case:
    // it answers at once with the reason (consent, policy, daily limit).
    if ((cloudAllowed || !hasLocalAmount) && context.mounted) {
      final cloud = await _session.runSmartEntry(
        input: SmartEntryTextInput(text),
        local: local,
        languageCode: languageCode,
      );
      if (!isCurrentGeneration() ||
          text != _session.quickEntryController.text.trim()) {
        '[AI_PARSING] [GEMINI] ⚠️ Entry changed during the cloud call | dropped'
            .Log('QuickEntryTextInput');
        resetParsingIfCurrent();
        return;
      }
      if (cloud.errorKey != null) {
        resetParsingIfCurrent();
        _session.quickEntryErrorKey.value = cloud.errorKey;
        return;
      }
      rows = cloud.rows;
    }
    resetParsingIfCurrent();

    // Nothing from the cloud: what the device read, when it found an amount.
    if (rows.isEmpty && hasLocalAmount) rows = [local];
    if (rows.isEmpty) {
      _session.quickEntryErrorKey.value =
          PrjLocaleKeys.quick_entry_could_not_parse;
      return;
    }
    if (context.mounted) await _session.deliverQuickEntryRows(context, rows);
  }
}
