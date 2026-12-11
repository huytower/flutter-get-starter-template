import 'package:cc_sdk/export_cc_sdk.dart';
import 'package:easy_localization/easy_localization.dart' as el;
import 'package:flutter/material.dart';
import 'package:message/export_message.dart';
import 'package:permission_handler/permission_handler.dart';

import '../../../../core/quick_entry/quick_entry_speech_locale.dart';
import 'quick_entry_session.dart';

/// Voice quick entry: microphone permission, dictation into the quick-entry
/// field, and submitting when dictation ends. Owned by a [QuickEntrySession].
class QuickEntryVoiceInput {
  QuickEntryVoiceInput(this._session);

  final QuickEntrySession _session;

  /// Ends the dictation in progress, at most once; null while idle. Both the
  /// recognizer's stop callback and a tap on the mic go through it, so one
  /// dictation is submitted once however it ends.
  void Function({required bool shouldSubmit})? _endDictation;

  bool get _hasListening => _session.hasListeningQuickEntry.value;

  Future<void> toggleVoiceQuickEntry(BuildContext context) async {
    if (!_session.handler.parser.canUseAiSmartEntry) return;

    '[VoiceWorkflow] 🟢 toggleVoiceQuickEntry triggered | isListening=$_hasListening'
        .Log('QuickEntryInput');

    if (_hasListening) {
      '[VoiceWorkflow] 🛑 Manual stop requested'.Log('QuickEntryInput');
      await _stopDictation(shouldSubmit: true);
      return;
    }
    // A receipt scan holds the parse lock: text dictated now could not be
    // submitted, so the mic waits for the scan to finish.
    if (_session.hasParsingQuickEntry.value) return;
    await _startDictation(context);
  }

  /// Stops dictation without submitting what was heard (the user left the
  /// tab), so nothing is saved on a screen they no longer see.
  Future<void> cancelVoiceQuickEntry() async {
    if (!_hasListening) return;
    '[VoiceWorkflow] ⏹️ Dictation cancelled'.Log('QuickEntryInput');
    await _stopDictation(shouldSubmit: false);
  }

  Future<void> _stopDictation({required bool shouldSubmit}) async {
    // Cancelling marks the dictation ended first, so the recognizer's stop
    // callback cannot submit it. Submitting lets the recognizer deliver its
    // last words first, then ends it here if the callback did not.
    if (!shouldSubmit) _endDictation?.call(shouldSubmit: false);
    final end = _endDictation;
    await _session.handler.speech.stopListening();
    end?.call(shouldSubmit: shouldSubmit);
    // The recognizer is one per app: if this session never got it (another
    // form held it), nothing above reset the mic state.
    if (_hasListening && _endDictation == null) {
      _session.hasListeningQuickEntry.value = false;
    }
  }

  Future<void> _startDictation(BuildContext context) async {
    final languageCode = el.EasyLocalization.of(context)?.locale.languageCode;

    // A permission the user turned off for good can only come back from
    // Settings: the second tap after the message opens it.
    if (await Permission.microphone.isPermanentlyDenied) {
      '[VoiceWorkflow] 🔒 Microphone permanently denied | opening Settings'.Log(
        'QuickEntryInput',
      );
      await openAppSettings();
      return;
    }
    final status = await Permission.microphone.request();
    '[VoiceWorkflow] 🔒 Microphone permission status: $status'.Log(
      'QuickEntryInput',
    );
    if (_session.hasQuickEntryDisposed) return;
    if (!status.isGranted) {
      _session.handler.analytics.logVoice(outcome: 'permission_denied');
      _session.quickEntryErrorKey.value = status.isPermanentlyDenied
          ? PrjLocaleKeys.quick_entry_mic_open_settings
          : PrjLocaleKeys.quick_entry_mic_permission_denied;
      return;
    }
    // The recognizer listens in the app language when the device has it.
    final localeId = QuickEntrySpeechLocale.pick(
      languageCode: languageCode,
      available: await _session.handler.speech.localeIds(),
    );
    '[VoiceWorkflow] 🌐 Speech locale: $localeId (app language $languageCode)'
        .Log('QuickEntryInput');
    if (_session.hasQuickEntryDisposed || !context.mounted || _hasListening) {
      return;
    }

    _session.host.hideKeypad();
    _session.quickEntryErrorKey.value = null;
    _session.hasListeningQuickEntry.value = true;

    var hasEnded = false;
    void end({required bool shouldSubmit}) {
      if (hasEnded) return;
      hasEnded = true;
      _endDictation = null;
      if (_session.hasQuickEntryDisposed) return;
      _session.hasListeningQuickEntry.value = false;
      _session.cancelAutoSaveCountdown();
      if (!shouldSubmit || !context.mounted) return;

      final text = _session.quickEntryController.text.trim();
      if (text.isEmpty) return;
      '[VoiceWorkflow] 🚀 Submitting voice result | text="$text"'.Log(
        'QuickEntryInput',
      );
      _session.submitQuickEntry(context);
    }

    _endDictation = end;
    final started = await _session.handler.speech.startListening(
      localeId: localeId,
      onResult: (recognizedWords, hasFinal) {
        // Words arriving after the dictation ended would change the text
        // after it was submitted (or after the user left the tab).
        if (hasEnded || _session.hasQuickEntryDisposed) return;
        '[VoiceWorkflow] 🗣️ Voice recognized words: "$recognizedWords" | isFinal=$hasFinal'
            .Log('QuickEntryInput');

        _session.quickEntryController.text = recognizedWords;
        _session.quickEntryController.selection = TextSelection.collapsed(
          offset: recognizedWords.length,
        );
      },
      onListeningStopped: () {
        '[VoiceWorkflow] 🏁 Voice listening session completed'.Log(
          'QuickEntryInput',
        );
        end(shouldSubmit: true);
      },
    );

    if (started) {
      _session.handler.analytics.logVoice(outcome: 'started');
      return;
    }
    if (hasEnded) return;
    '[VoiceWorkflow] ❌ Failed to start speech recognizer'.Log(
      'QuickEntryInput',
    );
    _session.handler.analytics.logVoice(outcome: 'unavailable');
    end(shouldSubmit: false);
    if (_session.hasQuickEntryDisposed) return;
    // Mic permission is granted at this point: the recognizer itself is
    // missing or not allowed (iOS speech recognition permission).
    _session.quickEntryErrorKey.value =
        PrjLocaleKeys.quick_entry_speech_unavailable;
  }
}
