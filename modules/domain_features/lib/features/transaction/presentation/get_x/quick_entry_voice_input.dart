import 'dart:async';

import 'package:cc_sdk/export_cc_sdk.dart';
import 'package:easy_localization/easy_localization.dart' as el;
import 'package:flutter/material.dart';
import 'package:message/export_message.dart';
import 'package:permission_handler/permission_handler.dart';

import '../../../../core/quick_entry/quick_entry_speech_locale.dart';
import 'quick_entry_session.dart';

/// Voice quick entry: microphone permission, dictation into the quick-entry
/// field, and submitting when dictation ends. Owned by a [QuickEntrySession].
///
/// A dictation is short and always ends by itself: after [pauseFor] without
/// new words, after [listenFor] at most, or, should the recognizer miss both,
/// when the watchdog fires [watchdogGrace] later. The words then go straight
/// to [QuickEntrySession.submitQuickEntry]; nothing waits for the user.
class QuickEntryVoiceInput {
  QuickEntryVoiceInput(this._session);

  /// Longest dictation: a quick entry is one short sentence, and a
  /// microphone left open drains the battery.
  static const Duration listenFor = Duration(seconds: 15);

  /// Silence that ends a dictation.
  static const Duration pauseFor = Duration(seconds: 2);

  /// Ends a dictation the recognizer did not end within [listenFor].
  static const Duration watchdogGrace = Duration(seconds: 3);

  /// Once listening stops, how long to wait for the recognizer's final words
  /// before submitting what was heard so far. The plugin sends its own final
  /// result within 2 s of stopping.
  static const Duration finalResultWait = Duration(milliseconds: 2500);

  final QuickEntrySession _session;

  /// Ends the dictation in progress, at most once; null while idle. The
  /// recognizer's callbacks, a tap on the mic and the watchdog all go
  /// through it, so one dictation is submitted once however it ends.
  void Function({required bool shouldSubmit})? _endDictation;

  /// True from the tap until the recognizer runs (permission, locales).
  bool _hasStarting = false;

  /// Set by a tap (or leaving the tab) while [_hasStarting]: the start stops
  /// at its next step instead of opening the microphone.
  bool _hasStartCancelled = false;
  Timer? _watchdog;
  Timer? _finalWait;

  bool get _hasListening => _session.hasListeningQuickEntry.value;

  Future<void> toggleVoiceQuickEntry(BuildContext context) async {
    if (!_session.handler.parser.canUseAiSmartEntry) return;

    '[VoiceWorkflow] 🟢 toggleVoiceQuickEntry triggered | isListening=$_hasListening'
        .Log('QuickEntryInput');

    if (_hasStarting) {
      // Tapped again while the recognizer is still starting.
      _cancelStart();
      return;
    }
    if (_hasListening) {
      '[VoiceWorkflow] 🛑 Manual stop requested'.Log('QuickEntryInput');
      await _stopDictation(shouldSubmit: true);
      return;
    }
    // A receipt scan or a parse holds the lock: text dictated now could not
    // be submitted, so the mic waits for it to finish.
    if (_session.hasParsingQuickEntry.value) return;
    _hasStarting = true;
    _hasStartCancelled = false;
    try {
      await _startDictation(context);
    } finally {
      _hasStarting = false;
    }
  }

  /// Stops dictation without submitting what was heard (the user left the
  /// tab or the app), so nothing is saved on a screen they no longer see.
  Future<void> cancelVoiceQuickEntry() async {
    if (_hasStarting) _cancelStart();
    if (!_hasListening) return;
    '[VoiceWorkflow] ⏹️ Dictation cancelled'.Log('QuickEntryInput');
    await _stopDictation(shouldSubmit: false);
  }

  void _cancelStart() {
    '[VoiceWorkflow] ⏹️ Start cancelled'.Log('QuickEntryInput');
    _hasStartCancelled = true;
    _session.hasListeningQuickEntry.value = false;
  }

  Future<void> _stopDictation({required bool shouldSubmit}) async {
    final end = _endDictation;
    // Cancelling marks the dictation ended first, so the recognizer's stop
    // callback cannot submit it.
    if (!shouldSubmit) end?.call(shouldSubmit: false);
    await _session.handler.speech.stopListening();
    // Submitting lets the recognizer deliver its last words first (the stop
    // callback waits for them), then ends it here if they never come.
    if (shouldSubmit && end != null && identical(_endDictation, end)) {
      _finalWait ??= Timer(finalResultWait, () => end(shouldSubmit: true));
    }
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
    if (_session.hasQuickEntryDisposed || _hasStartCancelled) return;
    if (!status.isGranted) {
      _session.handler.analytics.logVoice(outcome: 'permission_denied');
      _session.quickEntryErrorKey.value = status.isPermanentlyDenied
          ? PrjLocaleKeys.quick_entry_mic_open_settings
          : PrjLocaleKeys.quick_entry_mic_permission_denied;
      return;
    }

    // Shown as listening from here, so the tap is answered at once while the
    // recognizer prepares. The field shows exactly what is heard.
    _session.host.hideKeypad();
    _session.quickEntryErrorKey.value = null;
    _session.quickEntryController.clear();
    _session.hasListeningQuickEntry.value = true;

    // The recognizer listens in the app language when the device has it.
    final localeId = QuickEntrySpeechLocale.pick(
      languageCode: languageCode,
      available: await _session.handler.speech.localeIds(),
    );
    '[VoiceWorkflow] 🌐 Speech locale: $localeId (app language $languageCode)'
        .Log('QuickEntryInput');
    if (_session.hasQuickEntryDisposed) return;
    // Cancelled while preparing: a second tap, or the user left the tab.
    if (!context.mounted || _hasStartCancelled) {
      _session.hasListeningQuickEntry.value = false;
      return;
    }

    final end = _dictationEnd(context);
    _endDictation = end;
    _watchdog = Timer(listenFor + watchdogGrace, () {
      '[VoiceWorkflow] ⏱️ Recognizer still running | stopping it'.Log(
        'QuickEntryInput',
      );
      unawaited(_stopDictation(shouldSubmit: true));
    });
    final started = await _session.handler.speech.startListening(
      localeId: localeId,
      listenFor: listenFor,
      pauseFor: pauseFor,
      onResult: (recognizedWords, hasFinal) {
        // Words arriving after the dictation ended would change the text
        // after it was submitted (or after the user left the tab).
        if (!identical(_endDictation, end) || _session.hasQuickEntryDisposed) {
          return;
        }
        '[VoiceWorkflow] 🗣️ Voice recognized words: "$recognizedWords" | isFinal=$hasFinal'
            .Log('QuickEntryInput');
        _session.quickEntryController.value = TextEditingValue(
          text: recognizedWords,
          selection: TextSelection.collapsed(offset: recognizedWords.length),
        );
        if (hasFinal) end(shouldSubmit: true);
      },
      onListeningStopped: () {
        if (!identical(_endDictation, end)) return;
        '[VoiceWorkflow] 🏁 Voice listening stopped'.Log('QuickEntryInput');
        // Nothing heard: nothing to wait for.
        if (_session.quickEntryController.text.trim().isEmpty) {
          end(shouldSubmit: true);
          return;
        }
        _finalWait ??= Timer(finalResultWait, () => end(shouldSubmit: true));
      },
    );

    if (started) {
      _session.handler.analytics.logVoice(outcome: 'started');
      // Cancelled while the recognizer was starting.
      if (_hasStartCancelled && identical(_endDictation, end)) {
        await _stopDictation(shouldSubmit: false);
      }
      return;
    }
    if (!identical(_endDictation, end)) return;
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

  /// The one way a dictation started in [context] ends: stops the timers,
  /// resets the mic, and submits what was heard (or says nothing was).
  void Function({required bool shouldSubmit}) _dictationEnd(
    BuildContext context,
  ) {
    late final void Function({required bool shouldSubmit}) end;
    return end = ({required bool shouldSubmit}) {
      if (!identical(_endDictation, end)) return;
      _endDictation = null;
      _watchdog?.cancel();
      _watchdog = null;
      _finalWait?.cancel();
      _finalWait = null;
      if (_session.hasQuickEntryDisposed) return;
      _session.hasListeningQuickEntry.value = false;
      if (!shouldSubmit) {
        // Words that were never sent are not an entry: nothing is kept.
        _session.quickEntryController.clear();
        return;
      }
      if (!context.mounted) return;

      final text = _session.quickEntryController.text.trim();
      if (text.isEmpty) {
        _session.quickEntryErrorKey.value =
            PrjLocaleKeys.quick_entry_voice_no_speech;
        return;
      }
      '[VoiceWorkflow] 🚀 Submitting voice result | length=${text.length}'.Log(
        'QuickEntryInput',
      );
      unawaited(_session.submitQuickEntry(context));
    };
  }
}
