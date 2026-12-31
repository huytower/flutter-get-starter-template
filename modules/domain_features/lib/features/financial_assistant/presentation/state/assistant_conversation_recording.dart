part of 'assistant_conversation.dart';

extension AssistantConversationRecording on AssistantConversation {
  Future<void> _check(
    bool Function() current, {
    List<TransactionEntity> approvedDuplicates = const [],
  }) async {
    final request = _request;
    if (request == null || request.action != 'record' || !_hasWriteIntent)
      return;

    final loaded = await _loadCatalog();
    if (!current()) return;
    final catalog = loaded.tryGetSuccess();
    if (catalog == null) return _retryNotice();

    if (_recordId case final id?) {
      final existing = await _ledger.find(id);
      if (!current()) return;
      if (existing.isError()) return _retryNotice();
      if (existing.tryGetSuccess() case final record?) {
        return _verify(record, catalog);
      }
      if (_expected != null) return _retryNotice();
    }

    if (AssistantOperation.assets.contains(request.type) &&
        !catalog.allowedAssetTypes.contains(request.type)) {
      _say(
        AssistantOperation.isInvestment(request.type)
            ? PrjLocaleKeys.level_lock_investment_desc
            : PrjLocaleKeys.level_lock_liability_desc,
      );
      return;
    }

    final missing = const AssistantExplicitFields().missing(request, catalog);
    if (missing.isNotEmpty) {
      _say(PrjLocaleKeys.assistant_missing, {'fields': missing.join(', ')});
      return;
    }
    final now = DateTime.now();
    final day = request.date ?? DateUtils.dateOnly(now);
    final year = ReportRange.yearly.bounds(now);
    if (day.isBefore(year.start)) {
      final proposed = DateTime(
        year.start.year,
        year.start.month,
        1,
        day.hour,
        day.minute,
      );
      _suggestedDate = proposed;
      _say(PrjLocaleKeys.assistant_old_date, {
        'date': el.DateFormat.yMd().format(proposed),
      });
      _say(PrjLocaleKeys.assistant_date_proposal, {
        'amount': request.amount == null
            ? '—'
            : MoneyFormatter.formatWithSymbol(
                request.amount!,
                currencyCode: request.currency,
              ),
        'date': el.DateFormat.yMd().add_Hm().format(proposed),
        'wallet': _walletLabel(catalog, request.walletId),
        'note': request.note ?? '—',
      });
      _say(PrjLocaleKeys.assistant_date_question);
      return;
    }
    if (day.isAfter(now)) return _say(PrjLocaleKeys.assistant_future_date);

    final resolved = await _ledger.resolve(request, catalog);
    if (!current()) return;
    final entry = resolved.tryGetSuccess();
    if (entry == null) {
      final failure = resolved.tryGetError();
      if (failure?.message == PrjLocaleKeys.assistant_missing) {
        messages.add(
          AssistantMessage(
            el.tr(
              PrjLocaleKeys.assistant_missing,
              namedArgs: {
                'fields': const AssistantExplicitFields()
                    .missing(request, catalog)
                    .join(', '),
              },
            ),
          ),
        );
      } else if (failure?.message ==
          PrjLocaleKeys.transaction_validation_transfer_wallets_different) {
        _say(failure!.message);
      } else {
        _retryNotice();
      }
      return;
    }
    final duplicates = await _ledger.duplicates(entry);
    if (!current()) return;
    final matches = duplicates.tryGetSuccess();
    if (matches == null) return _retryNotice();
    if (matches.any((record) => !approvedDuplicates.contains(record))) {
      _hasDuplicate = true;
      _duplicateMatches = matches;
      canContinue = true;
      showSuggestions = false;
      messages.removeWhere((message) => message.hasDuplicate);
      _showRecord(matches.first, catalog, saved: false, hasDuplicate: true);
      return;
    }

    _writtenEntry = entry;
    final id = _recordId ??= _newRecordId(now);
    _stage(PrjLocaleKeys.assistant_saving);
    final result = await _ledger.record(entry, id: id, canWrite: current);
    if (!current()) return;
    final expected = result.tryGetSuccess();
    if (expected == null) {
      final failure = result.tryGetError();
      canRetry = true;
      _say(failure?.message ?? PrjLocaleKeys.assistant_unavailable);
      return;
    }
    _expected = expected;
    final saved = await _ledger.find(id);
    if (!current()) return;
    final record = saved.tryGetSuccess();
    if (record == null) {
      canRetry = true;
      _say(PrjLocaleKeys.assistant_verify_pending);
    } else {
      await _verify(record, catalog);
    }
  }

  Future<void> _verify(
    TransactionEntity record,
    AssistantCatalog catalog,
  ) async {
    final current = _scope();
    final expected = _expected;
    final entry = _writtenEntry;
    final day = entry?.date;
    final hasExpectedDate = expected != null
        ? record.date.isAtSameMomentAs(expected.date)
        : day != null &&
              (DateUtils.isSameDay(day, DateTime.now())
                  ? DateUtils.isSameDay(record.date, day)
                  : record.date.isAtSameMomentAs(day));
    final linksValid = entry != null && await _ledger.verify(entry, record);
    if (!current()) return;
    if (record.hasDeleted ||
        entry == null ||
        record.id != _recordId ||
        !hasExpectedDate ||
        record.amount != entry.walletAmount ||
        record.type != entry.transactionType ||
        record.currencyCode != entry.wallet.currencyCode ||
        record.walletId != entry.wallet.id ||
        record.categoryId != entry.category.id ||
        record.note != entry.note ||
        !linksValid) {
      canRetry = true;
      _say(PrjLocaleKeys.assistant_verify_pending);
      return;
    }
    lastSaved = record;
    draftCatalog = AssistantCatalog(
      catalog.wallets,
      catalog.categories,
      investments: catalog.investments,
      liabilities: catalog.liabilities,
      allowedAssetTypes: catalog.allowedAssetTypes,
    );
    _showRecord(record, catalog, saved: true);
    _clearRequest();
    unawaited(_prepareDraft());
  }

  void _showRecord(
    TransactionEntity record,
    AssistantCatalog catalog, {
    required bool saved,
    bool hasDuplicate = false,
  }) {
    while (messages.where((message) => message.transaction != null).length >=
        5) {
      messages.removeAt(
        messages.indexWhere((message) => message.transaction != null),
      );
    }
    final asset = catalog.investment(record.investmentWalletId);
    final destination =
        _writtenEntry?.destination ??
        catalog.wallet(_request?.destinationWalletId);
    final key = saved
        ? PrjLocaleKeys.assistant_saved
        : PrjLocaleKeys.assistant_existing;
    messages.add(
      AssistantMessage(
        el.tr(
          key,
          namedArgs: {
            'amount': MoneyFormatter.formatWithSymbol(
              record.amount,
              currencyCode: record.currencyCode,
            ),
            'date': el.DateFormat.yMd().add_Hm().format(record.date),
            'wallet': _walletLabel(catalog, record.walletId),
            'note': record.note ?? '—',
          },
        ),
        transaction: record,
        hasDuplicate: hasDuplicate,
        verifiedAssetName: destination != null
            ? '${el.tr(PrjLocaleKeys.transaction_transfer_to)}: ${catalog.walletLabel(destination)}'
            : asset == null
            ? null
            : catalog.walletLabel(asset),
        verifiedWalletName: _walletLabel(catalog, record.walletId),
      ),
    );
  }

  String _walletLabel(AssistantCatalog catalog, String? id) {
    final wallet = catalog.wallet(id);
    return wallet == null ? '—' : catalog.walletLabel(wallet);
  }

  static String _newRecordId(DateTime now) {
    final random = Random.secure();
    final suffix = List.generate(
      4,
      (_) => random.nextInt(1 << 30).toRadixString(36),
    ).join();
    return '${now.microsecondsSinceEpoch}_assistant_$suffix';
  }
}
