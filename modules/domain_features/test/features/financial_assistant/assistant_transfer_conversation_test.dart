import 'package:cc_bridge/export_cc_bridge.dart' show SessionContract;
import 'package:cc_sdk/export_cc_sdk.dart' show CcAiImage;
import 'package:cc_sdk_data/export_cc_sdk_data.dart';
import 'package:domain_features/core/domain/entities/transaction_entity.dart';
import 'package:domain_features/core/domain/entities/wallet_entity.dart';
import 'package:domain_features/features/financial_assistant/domain/entities/assistant_catalog.dart';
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
      translations: Translations(
        (await const CodegenLoader().load('', const Locale('vi')))!,
      ),
    ),
  );

  test(
    'chat records both transfer legs at LV1, shows destination and asks on duplicate',
    () async {
      final fixture = AssetLedgerFixture();
      fixture.levels.level = 1;
      final bank = fixture.liquid.copyWith(
        id: 'bank',
        name: 'VCB',
        type: WalletType.bank,
      );
      fixture.wallets.items[bank.id] = bank;
      final catalog = AssistantCatalog([fixture.liquid, bank], []);
      final chat = AssistantConversation(
        _Interpret(
          AssistantRequest(
            action: 'record',
            type: TransactionType.transferOut,
            amount: 100,
            walletId: 'cash',
            destinationWalletId: 'bank',
            date: assetDate,
          ),
        ),
        _Catalog(catalog),
        fixture.ledger,
        _Session(),
      );
      addTearDown(chat.dispose);
      await chat.submitDraft('Chuyển 100 từ Tiền mặt sang VCB', 'vi');
      expect(
        chat.lastSaved?.type,
        TransactionType.transferOut,
        reason: chat.messages.map((message) => message.text).join('\n'),
      );
      expect(chat.messages.last.verifiedAssetName, contains('VCB'));
      expect(chat.canRetry, isFalse);
      expect(fixture.transactions.items, hasLength(2));
      final firstId = chat.lastSaved!.id;
      await chat.submitDraft('Chuyển 100 từ Tiền mặt sang VCB', 'vi');
      expect(chat.hasDuplicateBlock, isTrue);
      expect(fixture.transactions.items, hasLength(2));
      expect(chat.messages.last.verifiedAssetName, contains('VCB'));
      await chat.continueRecording();
      expect(chat.lastSaved!.id, isNot(firstId));
      expect(fixture.transactions.items, hasLength(4));
    },
  );

  test('a missing destination asks for it and never writes', () async {
    final fixture = AssetLedgerFixture();
    final chat = AssistantConversation(
      _Interpret(
        const AssistantRequest(
          action: 'record',
          type: TransactionType.transferOut,
          amount: 100,
          walletId: 'cash',
        ),
      ),
      _Catalog(fixture.catalog),
      fixture.ledger,
      _Session(),
    );
    addTearDown(chat.dispose);
    await chat.submitDraft('Chuyển 100 từ Tiền mặt', 'vi');
    expect(chat.lastSaved, isNull);
    expect(fixture.transactions.items, isEmpty);
    expect(chat.messages.last.text, contains('Ví nhận'));
  });
}

class _Session extends Fake implements SessionContract {
  @override
  CcUserEntity? get currentUser => null;
  @override
  Stream<CcUserEntity?> get userStream => const Stream.empty();
}

class _Catalog extends Fake implements LoadAssistantCatalogUseCase {
  _Catalog(this.catalog);
  final AssistantCatalog catalog;
  @override
  Future<Result<AssistantCatalog, CcFailure>> call() async => Success(catalog);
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
