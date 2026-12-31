import 'dart:async';
import 'dart:math';

import 'package:cc_bridge/export_cc_bridge.dart';
import 'package:cc_micro_features/export_micro_features.dart'
    show CcMfLocaleKeys;
import 'package:cc_sdk/export_cc_sdk.dart' hide getIt;
import 'package:easy_localization/easy_localization.dart' as el;
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart' show DateUtils;
import 'package:message/export_message.dart';

import '../../../../core/constant/currency_constants.dart';
import '../../../../core/currency/money_formatter.dart';
import '../../../../core/domain/entities/transaction_entity.dart';
import '../../../report/domain/report_range.dart';
import '../../domain/entities/assistant_catalog.dart';
import '../../domain/entities/assistant_entry.dart';
import '../../domain/entities/assistant_explicit_fields.dart';
import '../../domain/entities/assistant_operation.dart';
import '../../domain/entities/assistant_request.dart';
import '../../domain/entities/assistant_write_intent.dart';
import '../../domain/usecases/assistant_ledger.dart';
import '../../domain/usecases/interpret_assistant_request_usecase.dart';
import '../../domain/usecases/load_assistant_catalog_usecase.dart';
import 'assistant_message.dart';

part 'assistant_conversation_duplicates.dart';
part 'assistant_conversation_recording.dart';
part 'assistant_conversation_submission.dart';

/// One route owns one conversation. None of its content is persisted.
class AssistantConversation extends ChangeNotifier {
  AssistantConversation(
    this._interpret,
    this._loadCatalog,
    this._ledger,
    this._session,
  ) {
    _account = _session.currentUser?.id;
    unawaited(_prepareDraft());
    _subscription = _session.userStream.listen((_) {
      if (_account == _session.currentUser?.id) return;
      _account = _session.currentUser?.id;
      _invalidateDraft();
      messages.clear();
      lastSaved = null;
      draftCatalog = const AssistantCatalog([], []);
      unawaited(_prepareDraft());
      _clearRequest();
      _retryInterpret = null;
      progress = null;
      notifyListeners();
    });
  }

  final InterpretAssistantRequestUseCase _interpret;
  final LoadAssistantCatalogUseCase _loadCatalog;
  final AssistantLedger _ledger;
  final SessionContract _session;
  late final StreamSubscription<Object?> _subscription;
  String? _account;
  int _generation = 0;
  bool _hasDisposed = false;
  Completer<bool>? _draftStop;
  final messages = <AssistantMessage>[];
  String? progress;
  bool get hasBusy => progress != null;

  AssistantRequest? _request;
  DateTime? _suggestedDate;
  bool _hasWriteIntent = false;
  bool _hasDuplicate = false;
  List<TransactionEntity> _duplicateMatches = [];
  bool get hasDuplicateBlock => _hasDuplicate;
  bool showSuggestions = false;
  bool canContinue = false;
  bool canRetry = false;
  String? _recordId;
  TransactionEntity? _expected;
  AssistantEntry? _writtenEntry;
  TransactionEntity? lastSaved;
  AssistantCatalog draftCatalog = const AssistantCatalog([], []);
  void _publishDraftCatalog(AssistantCatalog book) {
    draftCatalog = book;
    notifyListeners();
  }

  bool get canStop => hasBusy && _recordId == null;
  Future<void> refreshCatalog() => _prepareDraft();
  Future<void> Function()? _retryInterpret;

  bool Function() _scope() {
    final generation = _generation;
    final account = _account;
    final currency = CurrencyConstants.currentPrimaryCurrency;
    return () =>
        !_hasDisposed &&
        generation == _generation &&
        account == _session.currentUser?.id &&
        currency == CurrencyConstants.currentPrimaryCurrency;
  }

  Future<void> _run(
    String stage,
    Future<void> Function(bool Function()) action,
  ) async {
    if (hasBusy || _hasDisposed) return;
    final current = _scope();
    final generation = _generation;
    _stage(stage);
    try {
      await action(current);
    } on Exception {
      if (current()) _retryNotice();
    } finally {
      if (!_hasDisposed && generation == _generation) {
        progress = null;
        notifyListeners();
      }
    }
  }

  Future<void> send(String text, String language, {CcAiImage? image}) async {
    if (hasBusy || (text.trim().isEmpty && image == null)) return;
    final input = text.trim();
    messages.removeWhere((message) => message.hasDuplicate);
    _duplicateMatches = [];
    _hasDuplicate = false;
    messages.add(
      AssistantMessage(
        input.isEmpty ? el.tr(CcMfLocaleKeys.assistant_photo_added) : text,
        hasUser: true,
      ),
    );
    canContinue = false;
    canRetry = false;
    _retryInterpret = null;
    showSuggestions = false;
    final hasDeclined = AssistantWriteIntent.declines(input);
    if (_expected != null || _recordId != null || hasDeclined) {
      _clearRequest();
      if (hasDeclined) {
        _say(PrjLocaleKeys.assistant_cancelled);
        notifyListeners();
        return;
      }
    }

    if (_suggestedDate != null &&
        image == null &&
        AssistantWriteIntent.acceptsDate(input)) {
      _request = _request?.withDate(_suggestedDate!);
      _suggestedDate = null;
      return _run(PrjLocaleKeys.assistant_checking, this._check);
    }
    _suggestedDate = null;
    if (AssistantWriteIntent.isReadOnly(input)) _hasWriteIntent = false;
    if (AssistantWriteIntent.authorizes(input)) _hasWriteIntent = true;
    _retryInterpret = () => _interpretInput(input, language, image);
    await _interpretInput(input, language, image);
  }

  Future<void> _interpretInput(
    String input,
    String language,
    CcAiImage? image,
  ) => _run(
    image == null
        ? PrjLocaleKeys.assistant_thinking
        : PrjLocaleKeys.assistant_reading,
    (current) async {
      final catalog = await _loadCatalog();
      if (!current()) return;
      final book = catalog.tryGetSuccess();
      if (book == null) return _retryNotice();
      draftCatalog = book;

      final result = await _interpret(
        text: input,
        conversation: messages
            .takeLast(6)
            .where((message) => message.transaction == null)
            .map((message) => message.text)
            .toList(),
        catalog: book,
        language: language,
        previous: _request,
        image: image,
        isCurrent: current,
      );
      if (!current()) return;
      final parsed = result.tryGetSuccess();
      if (parsed == null) return _retryNotice();

      _retryInterpret = null;
      if (parsed.evidence case final evidence?) {
        _say(PrjLocaleKeys.assistant_evidence, {'text': evidence});
      }

      if (parsed.action == 'chat') {
        _clearRequest();
        messages.add(
          AssistantMessage(
            parsed.reply ?? el.tr(PrjLocaleKeys.assistant_intro),
          ),
        );
        return;
      }
      _request = parsed;
      if (parsed.action == 'lookup') _hasWriteIntent = false;
      if (parsed.hasUnclearEvidence ||
          image != null && parsed.evidence == null) {
        _say(PrjLocaleKeys.assistant_unclear);
        return;
      }
      if (parsed.action == 'lookup') {
        _stage(PrjLocaleKeys.assistant_checking);
        final result = await _ledger.lookup(parsed, book);
        if (!current()) return;
        final matches = result.tryGetSuccess();
        if (matches == null) {
          _retryInterpret = () => _interpretInput(input, language, image);
          return _retryNotice();
        }
        if (matches.isEmpty)
          _say(PrjLocaleKeys.assistant_no_match, {
            'range': parsed.date == null
                ? el.tr(PrjLocaleKeys.assistant_whole_book)
                : el.DateFormat.yMd().format(parsed.date!),
          });
        for (final record in matches) _showRecord(record, book, saved: false);
        return;
      }
      if (parsed.action != 'record' || !_hasWriteIntent) {
        _say(PrjLocaleKeys.assistant_ask_intent);
        return;
      }
      _stage(PrjLocaleKeys.assistant_checking);
      await this._check(current);
    },
  );

  Future<void> retry() async {
    if (!canRetry || hasBusy) return;
    canRetry = false;
    final interpret = _retryInterpret;
    if (interpret != null) return interpret();
    await _run(PrjLocaleKeys.assistant_checking, this._check);
  }

  void dismissSuggestions() {
    showSuggestions = false;
    notifyListeners();
  }

  void _stage(String? value) {
    progress = value;
    notifyListeners();
  }

  void _say(String key, [Map<String, String>? args]) =>
      messages.add(AssistantMessage(el.tr(key, namedArgs: args)));

  void _retryNotice() {
    canRetry = true;
    _say(PrjLocaleKeys.assistant_unavailable);
  }

  void _clearRequest() {
    _duplicateMatches = [];
    messages.removeWhere((message) => message.hasDuplicate);
    _request = null;
    _recordId = null;
    _expected = null;
    _writtenEntry = null;
    _suggestedDate = null;
    _hasWriteIntent = false;
    _hasDuplicate = false;
    showSuggestions = false;
    canContinue = false;
    canRetry = false;
  }

  @override
  void dispose() {
    _hasDisposed = true;
    _invalidateDraft();
    unawaited(_subscription.cancel());
    super.dispose();
  }
}

extension on List<AssistantMessage> {
  Iterable<AssistantMessage> takeLast(int count) =>
      skip(max(length - count, 0));
}
