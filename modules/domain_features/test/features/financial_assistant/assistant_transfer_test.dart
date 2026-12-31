import 'package:domain_features/core/domain/entities/transaction_entity.dart';
import 'package:domain_features/core/domain/entities/wallet_entity.dart';
import 'package:domain_features/features/financial_assistant/domain/entities/assistant_catalog.dart';
import 'package:domain_features/features/financial_assistant/domain/entities/assistant_explicit_fields.dart';
import 'package:domain_features/features/financial_assistant/domain/entities/assistant_request.dart';
import 'package:domain_features/features/financial_assistant/domain/entities/assistant_write_intent.dart';
import 'package:domain_features/features/financial_assistant/presentation/widgets/financial_assistant_draft_suggestions.dart';
import 'package:easy_localization/src/localization.dart';
import 'package:easy_localization/src/translations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:message/export_message.dart';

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
    'explicit transfer preserves direction and refuses unknown/ambiguous names',
    () {
      final fixture = _Fixture();
      const parsed = AssistantRequest(
        action: 'record',
        type: TransactionType.transferOut,
        amount: 1,
        walletId: 'bank',
        destinationWalletId: 'cash',
      );
      final request = const AssistantExplicitFields().apply(
        'Chuyển 200K từ Tiền mặt sang VCB',
        parsed,
        fixture.catalog,
      );
      expect(request.amount, 200000);
      expect(request.walletId, 'cash');
      expect(request.destinationWalletId, 'bank');
      expect(request.withDate(assetDate).destinationWalletId, 'bank');
      final unknown = const AssistantExplicitFields().apply(
        'Chuyển 200 từ Không biết sang VCB',
        parsed,
        fixture.catalog,
      );
      expect(unknown.walletId, isNull);
      expect(
        const AssistantExplicitFields()
            .apply(
              'Chuyển 1000000000001 từ Tiền mặt sang VCB',
              parsed,
              fixture.catalog,
            )
            .amount,
        isNull,
      );
      final ambiguous = AssistantCatalog([
        fixture.assets.liquid,
        fixture.bank,
        fixture.bank.copyWith(id: 'other'),
      ], []);
      expect(
        const AssistantExplicitFields()
            .apply('Chuyển 200 từ Tiền mặt sang VCB', parsed, ambiguous)
            .destinationWalletId,
        isNull,
      );
      expect(
        AssistantWriteIntent.authorizes('Chuyển 200 từ Tiền mặt sang VCB'),
        isTrue,
      );
      expect(
        AssistantWriteIntent.authorizes('Đừng chuyển 200 từ Tiền mặt sang VCB'),
        isFalse,
      );
      expect(
        AssistantWriteIntent.authorizes(
          'Kiểm tra chuyển 200 từ Tiền mặt sang VCB',
        ),
        isFalse,
      );
    },
  );

  test(
    'guided draft asks for amount, source and destination without category',
    () async {
      final fixture = _Fixture();
      var opened = 0;
      final suggestions = FinancialAssistantDraftSuggestions(
        fixture.catalog,
        [],
        onTransfer: (_) async {
          opened++;
        },
      );
      final chip = suggestions.describe('').suggestions.single;
      expect(chip.icon, Icons.swap_horiz_rounded);
      expect(await chip.apply(_Context()), isNull);
      expect(opened, 1);
      final missingAmount = suggestions.describe('Chuyển tiền');
      expect(missingAmount.progress!.filled, 0);
      final source = suggestions.describe('Chuyển 100');
      final text = await source.suggestions.first.apply(_Context());
      final destination = suggestions.describe(text!);
      expect(destination.suggestions.map((tag) => tag.label), ['VCB']);
      final ready = await destination.suggestions.single.apply(_Context());
      expect(suggestions.describe(ready!).progress!.filled, 3);
      expect(
        const AssistantExplicitFields().missing(
          const AssistantExplicitFields().apply(
            ready,
            fixture.request(),
            fixture.catalog,
          ),
          fixture.catalog,
        ),
        isEmpty,
      );
    },
  );

  test(
    'LV1 transfer uses existing command, verifies both legs and retry is idempotent',
    () async {
      final fixture = _Fixture();
      fixture.assets.levels.level = 1;
      final entry = (await fixture.assets.ledger.resolve(
        fixture.request(),
        fixture.catalog,
      )).tryGetSuccess()!;
      final saved = await fixture.assets.ledger.record(
        entry,
        id: 'transfer',
        canWrite: () => true,
      );
      expect(saved.isSuccess(), isTrue);
      expect(fixture.assets.transactions.items.length, 2);
      expect(fixture.assets.transactions.items['transfer']!.walletId, 'cash');
      expect(
        fixture.assets.transactions.items['transfer_in']!.walletId,
        'bank',
      );
      expect(fixture.assets.transactions.items['transfer_in']!.amount, 100);
      expect(
        await fixture.assets.ledger.verify(entry, saved.tryGetSuccess()!),
        isTrue,
      );
      final writes = fixture.assets.transactions.writes;
      expect(
        (await fixture.assets.ledger.record(
          entry,
          id: 'transfer',
          canWrite: () => true,
        )).isSuccess(),
        isTrue,
      );
      expect(fixture.assets.transactions.writes, writes);
      expect(
        (await fixture.assets.ledger.duplicates(entry)).tryGetSuccess(),
        hasLength(1),
      );
      fixture.assets.transactions.items.remove('transfer_in');
      expect((await fixture.assets.ledger.duplicates(entry)).isError(), isTrue);
      expect(
        await fixture.assets.ledger.verify(entry, saved.tryGetSuccess()!),
        isFalse,
      );
      expect(
        (await fixture.assets.ledger.record(
          entry,
          id: 'transfer',
          canWrite: () => true,
        )).isError(),
        isTrue,
      );
      expect(fixture.assets.transactions.writes, writes);
    },
  );

  test('different destination is not a duplicate', () async {
    final fixture = _Fixture();
    final entry = (await fixture.assets.ledger.resolve(
      fixture.request(),
      fixture.catalog,
    )).tryGetSuccess()!;
    await fixture.assets.ledger.record(
      entry,
      id: 'transfer',
      canWrite: () => true,
    );
    final other = fixture.bank.copyWith(id: 'other');
    fixture.assets.wallets.items[other.id] = other;
    final otherCatalog = AssistantCatalog([
      ...fixture.catalog.wallets,
      other,
    ], []);
    final another = (await fixture.assets.ledger.resolve(
      fixture.request(destination: 'other'),
      otherCatalog,
    )).tryGetSuccess()!;
    expect(
      (await fixture.assets.ledger.duplicates(another)).tryGetSuccess(),
      isEmpty,
    );
  });

  test(
    'same wallet, missing wallet, investment wallet and insufficient funds cannot write',
    () async {
      final fixture = _Fixture();
      for (final destination in ['cash', 'missing', 'fund']) {
        expect(
          (await fixture.assets.ledger.resolve(
            fixture.request(destination: destination),
            AssistantCatalog([
              ...fixture.catalog.wallets,
              fixture.assets.position,
            ], []),
          )).isError(),
          isTrue,
        );
      }
      final entry = (await fixture.assets.ledger.resolve(
        fixture.request(),
        fixture.catalog,
      )).tryGetSuccess()!;
      fixture.assets.walletBalance.available = 0;
      expect(
        (await fixture.assets.ledger.record(
          entry,
          id: 'poor',
          canWrite: () => true,
        )).isError(),
        isTrue,
      );
      expect(fixture.assets.transactions.items, isEmpty);
    },
  );

  test(
    'cancellation between legs rolls back and FX failure writes nothing',
    () async {
      final fixture = _Fixture();
      var current = true;
      fixture.assets.transactions.onCreate = (_) {
        current = false;
      };
      final entry = (await fixture.assets.ledger.resolve(
        fixture.request(),
        fixture.catalog,
      )).tryGetSuccess()!;
      expect(
        (await fixture.assets.ledger.record(
          entry,
          id: 'cancelled',
          canWrite: () => current,
        )).isError(),
        isTrue,
      );
      expect(fixture.assets.transactions.items, isEmpty);
      fixture.assets.conversion.hasFailure = true;
      expect(
        (await fixture.assets.ledger.resolve(
          fixture.request(currency: 'JPY'),
          fixture.catalog,
        )).isError(),
        isTrue,
      );
    },
  );

  test(
    'both amounts use their wallet currencies and changed FX blocks saving',
    () async {
      final fixture = _Fixture();
      final bank = fixture.bank.copyWith(currencyCode: 'XYZ');
      fixture.assets.wallets.items[bank.id] = bank;
      final catalog = AssistantCatalog([fixture.assets.liquid, bank], []);
      fixture.assets.conversion.rates['$bookCurrency/XYZ'] = 2;
      final entry = (await fixture.assets.ledger.resolve(
        fixture.request(),
        catalog,
      )).tryGetSuccess()!;
      expect(entry.destinationAmount, 200);
      expect(
        (await fixture.assets.ledger.record(
          entry,
          id: 'fx',
          canWrite: () => true,
        )).isSuccess(),
        isTrue,
      );
      expect(fixture.assets.transactions.items['fx_in']!.amount, 200);
      fixture.assets.conversion.rates['$bookCurrency/XYZ'] = 3;
      expect(
        (await fixture.assets.ledger.record(
          entry,
          id: 'changed-fx',
          canWrite: () => true,
        )).isError(),
        isTrue,
      );
      expect(fixture.assets.transactions.items.length, 2);
    },
  );
}

class _Fixture {
  _Fixture() {
    bank = assets.liquid.copyWith(
      id: 'bank',
      name: 'VCB',
      type: WalletType.bank,
    );
    assets.wallets.items[bank.id] = bank;
  }
  final assets = AssetLedgerFixture();
  late final WalletEntity bank;
  AssistantCatalog get catalog => AssistantCatalog([assets.liquid, bank], []);
  AssistantRequest request({String destination = 'bank', String? currency}) =>
      AssistantRequest(
        action: 'record',
        type: TransactionType.transferOut,
        amount: 100,
        walletId: 'cash',
        destinationWalletId: destination,
        date: assetDate,
        currency: currency,
      );
}

class _Context extends Fake implements BuildContext {}
