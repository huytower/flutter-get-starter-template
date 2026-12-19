import 'dart:async';

import 'package:cc_bridge/export_cc_bridge.dart' show SessionContract;
import 'package:cc_sdk/export_cc_sdk.dart' show CcAiImage;
import 'package:cc_sdk_data/export_cc_sdk_data.dart';
import 'package:domain_features/features/financial_assistant/domain/entities/assistant_catalog.dart';
import 'package:domain_features/features/financial_assistant/domain/entities/assistant_operation.dart';
import 'package:domain_features/features/financial_assistant/domain/entities/assistant_request.dart';
import 'package:domain_features/features/financial_assistant/domain/usecases/interpret_assistant_request_usecase.dart';
import 'package:domain_features/features/financial_assistant/domain/usecases/load_assistant_catalog_usecase.dart';
import 'package:domain_features/features/financial_assistant/presentation/state/assistant_conversation.dart';
import 'package:easy_localization/src/localization.dart';
import 'package:easy_localization/src/translations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:message/export_message.dart';
import 'package:multiple_result/multiple_result.dart';

import 'asset_ledger_fixture.dart';

void main() {
  setUpAll(
    () async => Localization.load(
      const Locale('vi'),
      translations: Translations({
        ...(await const CodegenLoader().load('', const Locale('vi')))!,
        'test_invest': 'Quỹ',
        'test_debt': 'Khoản vay',
      }),
    ),
  );
  for (final type in AssistantOperation.assets) {
    test('$type is recorded and verified through the conversation', () async {
      final fixture = AssetLedgerFixture();
      final request = AssistantRequest(
        action: 'record',
        type: type,
        amount: 100,
        date: assetDate,
        walletId: 'cash',
        investmentWalletId: AssistantOperation.isInvestment(type)
            ? 'fund'
            : null,
        liabilityId: AssistantOperation.isDebt(type)
            ? AssistantOperation.isBorrow(type)
                  ? 'borrow'
                  : 'lend'
            : null,
      );
      final chat = AssistantConversation(
        _Interpret(request),
        _Catalog(fixture.catalog),
        fixture.ledger,
        _Session(),
      );
      addTearDown(chat.dispose);
      final sentence = '${AssistantOperation.label(type)} 100';
      expect(await chat.submitDraft(sentence, 'vi'), isTrue);
      expect(chat.lastSaved?.type, type);
      expect(chat.messages.first.text, sentence);
      expect(chat.messages.last.transaction?.id, chat.lastSaved?.id);
      expect(chat.canRetry, isFalse);
      expect(chat.hasBusy, isFalse);
      expect(chat.messages.last.verifiedWalletName, isNotNull);
      final writes = fixture.transactions.writes;
      await chat.submitDraft(sentence, 'vi');
      expect(chat.hasDuplicateBlock, isTrue);
      expect(chat.canContinue, isTrue);
      expect(fixture.transactions.writes, writes);
      expect(chat.messages.last.transaction?.id, chat.lastSaved?.id);
      expect(
        chat.messages.last.verifiedWalletName,
        fixture.catalog.walletLabel(fixture.liquid),
      );
      expect(chat.messages.last.hasDuplicate, isTrue);
      final firstId = chat.lastSaved!.id;
      chat.cancelDuplicate();
      expect(chat.hasDuplicateBlock, isFalse);
      expect(chat.messages.any((message) => message.hasDuplicate), isFalse);
      expect(fixture.transactions.writes, writes);
      await chat.submitDraft(sentence, 'vi');
      await chat.continueRecording();
      expect(chat.lastSaved!.id, isNot(firstId));
      expect(chat.hasDuplicateBlock, isFalse);
      expect(chat.messages.any((message) => message.hasDuplicate), isFalse);
      final confirmedWrites = fixture.transactions.writes;
      await chat.continueRecording();
      expect(fixture.transactions.writes, confirmedWrites);
    });
  }

  test('Stop during confirmed recheck prevents another write', () async {
    final fixture = AssetLedgerFixture();
    final catalog = _Catalog(fixture.catalog);
    final chat = AssistantConversation(
      _Interpret(
        AssistantRequest(
          action: 'record',
          type: 'investment_return',
          amount: 100,
          date: assetDate,
          walletId: 'cash',
          investmentWalletId: 'fund',
        ),
      ),
      catalog,
      fixture.ledger,
      _Session(),
    );
    addTearDown(chat.dispose);
    await chat.submitDraft('Thu lãi 100 từ Quỹ A', 'vi');
    await chat.submitDraft('Thu lãi 100 từ Quỹ A', 'vi');
    final writes = fixture.transactions.writes;
    final gate = Completer<void>();
    catalog.beforeLoad = gate.future;
    final pending = chat.continueRecording();
    expect(chat.canStop, isTrue);
    chat.stop();
    gate.complete();
    await pending;
    expect(fixture.transactions.writes, writes);
    expect(chat.hasBusy, isFalse);
    expect(chat.messages.any((message) => message.hasDuplicate), isFalse);
  });

  test('a new matching record requires a fresh confirmation', () async {
    final fixture = AssetLedgerFixture();
    final chat = AssistantConversation(
      _Interpret(
        AssistantRequest(
          action: 'record',
          type: 'investment_return',
          amount: 100,
          date: assetDate,
          walletId: 'cash',
          investmentWalletId: 'fund',
        ),
      ),
      _Catalog(fixture.catalog),
      fixture.ledger,
      _Session(),
    );
    addTearDown(chat.dispose);
    await chat.submitDraft('Thu lãi 100 từ Quỹ A', 'vi');
    await chat.submitDraft('Thu lãi 100 từ Quỹ A', 'vi');
    final writes = fixture.transactions.writes;
    fixture.transactions.items['another'] = chat.lastSaved!.copyWith(
      id: 'another',
    );
    await chat.continueRecording();
    expect(chat.hasDuplicateBlock, isTrue);
    expect(chat.messages.where((message) => message.hasDuplicate).length, 1);
    expect(fixture.transactions.writes, writes);
    await chat.continueRecording();
    expect(chat.hasDuplicateBlock, isFalse);
    expect(fixture.transactions.writes, writes + 1);
  });

  test(
    'retry verifies its committed asset even after access is revoked without another write',
    () async {
      final fixture = AssetLedgerFixture();
      final catalog = _Catalog(fixture.catalog);
      fixture.transactions.onCreate = (_) =>
          fixture.transactions.hiddenReads = 1;
      final chat = AssistantConversation(
        _Interpret(
          AssistantRequest(
            action: 'record',
            type: 'investment_return',
            amount: 100,
            date: assetDate,
            walletId: 'cash',
            investmentWalletId: 'fund',
          ),
        ),
        catalog,
        fixture.ledger,
        _Session(),
      );
      addTearDown(chat.dispose);
      await chat.submitDraft('Thu lãi 100 từ Quỹ A', 'vi');
      expect(chat.lastSaved, isNull);
      expect(chat.canRetry, isTrue);
      expect(fixture.transactions.items.length, 1);
      fixture.levels.level = 1;
      catalog.catalog = fixture.catalog;
      final writes = fixture.transactions.writes;
      await chat.retry();
      expect(chat.lastSaved?.type, 'investment_return');
      expect(fixture.transactions.writes, writes);
    },
  );

  test(
    'locked asset writes are rejected even if a model supplies valid IDs',
    () async {
      final fixture = AssetLedgerFixture()..levels.level = 1;
      final chat = AssistantConversation(
        _Interpret(
          AssistantRequest(
            action: 'record',
            type: 'investment_out',
            amount: 100,
            walletId: 'cash',
            investmentWalletId: 'fund',
            date: assetDate,
          ),
        ),
        _Catalog(fixture.catalog),
        fixture.ledger,
        _Session(),
      );
      addTearDown(chat.dispose);
      await chat.submitDraft('Góp vốn 100 vào Quỹ A', 'vi');
      expect(chat.lastSaved, isNull);
      expect(fixture.transactions.items, isEmpty);
    },
  );
}

class _Session extends Fake implements SessionContract {
  @override
  CcUserEntity? get currentUser => null;
  @override
  Stream<CcUserEntity?> get userStream => const Stream.empty();
}

class _Catalog extends Fake implements LoadAssistantCatalogUseCase {
  _Catalog(this.catalog);
  AssistantCatalog catalog;
  Future<void>? beforeLoad;
  @override
  Future<Result<AssistantCatalog, CcFailure>> call() async {
    if (beforeLoad case final wait?) await wait;
    return Success(catalog);
  }
}

class _Interpret extends Fake implements InterpretAssistantRequestUseCase {
  _Interpret(this.request);
  final AssistantRequest request;
  @override
  Future<Result<AssistantRequest, CcFailure>> call({
    required String text,
    required List<String> conversation,
    required AssistantCatalog catalog,
    required String language,
    required bool Function() isCurrent,
    AssistantRequest? previous,
    CcAiImage? image,
  }) async => Success(request);
}
