import 'package:domain_features/core/domain/entities/transaction_entity.dart';
import 'package:domain_features/features/financial_assistant/domain/entities/assistant_entry.dart';
import 'package:domain_features/features/financial_assistant/domain/entities/assistant_operation.dart';
import 'package:domain_features/features/financial_assistant/domain/entities/assistant_request.dart';
import 'package:domain_features/features/liability/domain/entities/liability_balance_entity.dart';
import 'package:easy_localization/src/localization.dart';
import 'package:easy_localization/src/translations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'asset_ledger_fixture.dart';

AssistantRequest request(String type) => AssistantRequest(
  action: 'record',
  type: type,
  amount: 100,
  date: assetDate,
  walletId: 'cash',
  investmentWalletId: AssistantOperation.isInvestment(type) ? 'fund' : null,
  liabilityId: AssistantOperation.isDebt(type)
      ? AssistantOperation.isBorrow(type)
            ? 'borrow'
            : 'lend'
      : null,
);

void main() {
  setUpAll(
    () => Localization.load(
      const Locale('vi'),
      translations: Translations({
        'test_invest': 'Quỹ',
        'test_debt': 'Khoản vay',
      }),
    ),
  );
  test(
    'suspected duplicates require matching fields and explicit minute, without time windows',
    () async {
      final fixture = AssetLedgerFixture();
      final base = (await fixture.ledger.resolve(
        request('investment_return'),
        fixture.catalog,
      )).tryGetSuccess()!;
      final date = assetDate.add(const Duration(hours: 9, minutes: 30));
      AssistantEntry proposal({bool hasTime = false, String note = ''}) =>
          AssistantEntry(
            type: base.type,
            investment: base.investment,
            investmentAmount: base.investmentAmount,
            liability: base.liability,
            wallet: base.wallet,
            category: base.category,
            date: date,
            bookAmount: base.bookAmount,
            walletAmount: base.walletAmount,
            hasTime: hasTime,
            note: note,
          );
      final record = TransactionEntity(
        id: 'candidate',
        type: base.transactionType,
        amount: base.walletAmount,
        category: 'Quỹ',
        categoryId: base.category.id,
        walletId: base.wallet.id,
        currencyCode: base.wallet.currencyCode,
        investmentWalletId: base.investment!.id,
        date: date,
      );
      Future<bool> matches(
        TransactionEntity candidate,
        AssistantEntry entry,
      ) async {
        fixture.transactions.items['candidate'] = candidate;
        return (await fixture.ledger.duplicates(
          entry,
        )).tryGetSuccess()!.isNotEmpty;
      }

      expect(await matches(record, proposal()), isTrue);
      expect(await matches(record.copyWith(amount: 101), proposal()), isFalse);
      expect(
        await matches(record.copyWith(categoryId: 'different'), proposal()),
        isFalse,
      );
      expect(
        await matches(record.copyWith(note: 'A different event'), proposal()),
        isFalse,
      );
      expect(
        await matches(
          record.copyWith(date: date.add(const Duration(minutes: 1))),
          proposal(hasTime: true),
        ),
        isFalse,
      );
      expect(
        await matches(
          record.copyWith(date: date.add(const Duration(hours: 2))),
          proposal(),
        ),
        isTrue,
      );
      expect(
        await matches(
          record.copyWith(note: ' Rent, apartment! '),
          proposal(note: 'rent apartment'),
        ),
        isTrue,
      );
    },
  );

  for (final type in AssistantOperation.assets) {
    test(
      '$type uses the form command, verifies linked records and retries without duplicates',
      () async {
        final fixture = AssetLedgerFixture();
        final entry = (await fixture.ledger.resolve(
          request(type),
          fixture.catalog,
        )).tryGetSuccess()!;
        final result = await fixture.ledger.record(
          entry,
          id: 'entry',
          canWrite: () => true,
        );
        expect(
          result.isSuccess(),
          isTrue,
          reason: result.tryGetError()?.message,
        );
        final record = result.tryGetSuccess()!;
        expect(record.type, type);
        expect(record.walletId, 'cash');
        expect(record.amount, 100);
        expect(await fixture.ledger.verify(entry, record), isTrue);
        expect(
          fixture.transactions.items.length,
          type == TransactionType.investmentOut ? 2 : 1,
        );
        final writes = fixture.transactions.writes;
        expect(
          (await fixture.ledger.record(
            entry,
            id: 'entry',
            canWrite: () => true,
          )).isSuccess(),
          isTrue,
        );
        expect(fixture.transactions.writes, writes);
        expect(
          (await fixture.ledger.duplicates(entry)).tryGetSuccess()!.length,
          1,
        );
        final matches = (await fixture.ledger.lookup(
          request(type),
          fixture.catalog,
        )).tryGetSuccess()!;
        expect(matches.length, 1);
        expect(matches.single.type, type);
      },
    );
  }

  test(
    'investment and liability gates follow level or VIP and are checked again before saving',
    () async {
      final fixture = AssetLedgerFixture();
      for (final (level, vip) in [
        (1, false),
        (2, false),
        (3, false),
        (1, true),
      ]) {
        fixture.levels.level = level;
        fixture.levels.hasVip = vip;
        expect(
          fixture.availability.allowedTypes
              .where(AssistantOperation.isInvestment)
              .length,
          level >= 2 || vip ? 2 : 0,
        );
        expect(
          fixture.availability.allowedTypes
              .where(AssistantOperation.isDebt)
              .length,
          level >= 3 || vip ? 4 : 0,
        );
      }
      fixture.levels.level = 3;
      fixture.levels.hasVip = false;
      final entry = (await fixture.ledger.resolve(
        request(TransactionType.investmentOut),
        fixture.catalog,
      )).tryGetSuccess()!;
      fixture.levels.level = 1;
      expect(
        (await fixture.ledger.record(
          entry,
          id: 'entry',
          canWrite: () => true,
        )).isError(),
        isTrue,
      );
      expect(fixture.transactions.items, isEmpty);
    },
  );

  test(
    'synthetic liabilities preserve their group for recording, lookup and duplicate checks',
    () async {
      final fixture = AssetLedgerFixture();
      final debt = fixture.liabilities.items
          .remove('borrow')!
          .copyWith(id: 'synthetic_borrow_group');
      fixture.balances.items = [
        LiabilityBalanceEntity(liability: debt, outstandingBalance: 1000),
      ];
      final input = AssistantRequest(
        action: 'record',
        type: TransactionType.debtRepay,
        amount: 100,
        date: assetDate,
        walletId: 'cash',
        liabilityId: debt.id,
      );
      final entry = (await fixture.ledger.resolve(
        input,
        fixture.catalog,
      )).tryGetSuccess()!;
      final record = (await fixture.ledger.record(
        entry,
        id: 'entry',
        canWrite: () => true,
      )).tryGetSuccess()!;
      expect(record.liabilityId, isNull);
      expect(
        (await fixture.ledger.lookup(
          input,
          fixture.catalog,
        )).tryGetSuccess()!.single.id,
        'entry',
      );
      expect(
        (await fixture.ledger.duplicates(entry)).tryGetSuccess()!.single.id,
        'entry',
      );
      fixture.transactions.items['entry'] = record.copyWith(
        category: 'Unrelated liability',
      );
      expect(
        (await fixture.ledger.lookup(input, fixture.catalog)).tryGetSuccess(),
        isEmpty,
      );
      expect((await fixture.ledger.duplicates(entry)).tryGetSuccess(), isEmpty);
    },
  );

  test(
    'repay rejects a lend selection and missing investment is not created',
    () async {
      final fixture = AssetLedgerFixture();
      for (final input in [
        const AssistantRequest(
          type: TransactionType.debtRepay,
          amount: 100,
          walletId: 'cash',
          liabilityId: 'lend',
        ),
        const AssistantRequest(
          type: TransactionType.investmentOut,
          amount: 100,
          walletId: 'cash',
          investmentWalletId: 'missing',
        ),
      ]) {
        expect(
          (await fixture.ledger.resolve(input, fixture.catalog)).isError(),
          isTrue,
        );
      }
      expect(fixture.transactions.items, isEmpty);
    },
  );

  for (final type in [
    TransactionType.investmentOut,
    TransactionType.debtRepay,
    TransactionType.debtLend,
  ]) {
    test('$type retains the form insufficient-balance check', () async {
      final fixture = AssetLedgerFixture()..walletBalance.available = 50;
      final entry = (await fixture.ledger.resolve(
        request(type),
        fixture.catalog,
      )).tryGetSuccess()!;
      expect(
        (await fixture.ledger.record(
          entry,
          id: 'entry',
          canWrite: () => true,
        )).isError(),
        isTrue,
      );
      expect(fixture.transactions.items, isEmpty);
    });
  }

  for (final type in [TransactionType.debtRepay, TransactionType.debtCollect]) {
    test('$type reloads outstanding before settling', () async {
      final fixture = AssetLedgerFixture();
      final entry = (await fixture.ledger.resolve(
        request(type),
        fixture.catalog,
      )).tryGetSuccess()!;
      fixture.balances.items = [
        for (final item in fixture.balances.items)
          LiabilityBalanceEntity(
            liability: item.liability,
            outstandingBalance: 50,
          ),
      ];
      expect(
        (await fixture.ledger.record(
          entry,
          id: 'entry',
          canWrite: () => true,
        )).isError(),
        isTrue,
      );
      expect(fixture.transactions.items, isEmpty);
    });
  }

  test(
    'contribution rolls back a failed mirror and a later retry creates one pair',
    () async {
      final fixture = AssetLedgerFixture()..transactions.failMirror = true;
      final entry = (await fixture.ledger.resolve(
        request(TransactionType.investmentOut),
        fixture.catalog,
      )).tryGetSuccess()!;
      expect(
        (await fixture.ledger.record(
          entry,
          id: 'entry',
          canWrite: () => true,
        )).isError(),
        isTrue,
      );
      expect(fixture.transactions.items, isEmpty);
      fixture.transactions.failMirror = false;
      expect(
        (await fixture.ledger.record(
          entry,
          id: 'entry',
          canWrite: () => true,
        )).isSuccess(),
        isTrue,
      );
      expect(fixture.transactions.items.length, 2);
      fixture.transactions.items.remove('entry_in');
      final writes = fixture.transactions.writes;
      expect(
        await fixture.ledger.verify(
          entry,
          fixture.transactions.items['entry']!,
        ),
        isFalse,
      );
      expect(
        (await fixture.ledger.record(
          entry,
          id: 'entry',
          canWrite: () => true,
        )).isError(),
        isTrue,
      );
      expect(fixture.transactions.writes, writes);
    },
  );

  test(
    'cross-currency contribution preserves both amounts and aborts if FX fails later',
    () async {
      final foreign = bookCurrency == 'EUR' ? 'USD' : 'EUR';
      final positionCurrency = bookCurrency == 'JPY' ? 'KRW' : 'JPY';
      final fixture = AssetLedgerFixture(
        liquidCurrency: foreign,
        investmentCurrency: positionCurrency,
      );
      fixture.conversion.rates.addAll({
        '$bookCurrency/$foreign': 2,
        '$bookCurrency/$positionCurrency': 3,
      });
      final entry = (await fixture.ledger.resolve(
        request(TransactionType.investmentOut),
        fixture.catalog,
      )).tryGetSuccess()!;
      expect(entry.walletAmount, 200);
      expect(entry.investmentAmount, 300);
      fixture.conversion.hasFailure = true;
      expect(
        (await fixture.ledger.record(
          entry,
          id: 'entry',
          canWrite: () => true,
        )).isError(),
        isTrue,
      );
      expect(fixture.transactions.items, isEmpty);
      fixture.conversion.hasFailure = false;
      expect(
        (await fixture.ledger.record(
          entry,
          id: 'entry',
          canWrite: () => true,
        )).isSuccess(),
        isTrue,
      );
      expect(fixture.transactions.items['entry']!.amount, 200);
      expect(fixture.transactions.items['entry_in']!.amount, 300);
    },
  );

  test(
    'suspected duplicates require matching fields and explicit minute, without time windows',
    () async {
      final fixture = AssetLedgerFixture();
      final base = (await fixture.ledger.resolve(
        request('investment_return'),
        fixture.catalog,
      )).tryGetSuccess()!;
      final date = assetDate.add(const Duration(hours: 9, minutes: 30));
      AssistantEntry proposal({bool hasTime = false, String note = ''}) =>
          AssistantEntry(
            type: base.type,
            investment: base.investment,
            investmentAmount: base.investmentAmount,
            liability: base.liability,
            wallet: base.wallet,
            category: base.category,
            date: date,
            bookAmount: base.bookAmount,
            walletAmount: base.walletAmount,
            hasTime: hasTime,
            note: note,
          );
      final record = TransactionEntity(
        id: 'candidate',
        type: base.transactionType,
        amount: base.walletAmount,
        category: 'Quỹ',
        categoryId: base.category.id,
        walletId: base.wallet.id,
        currencyCode: base.wallet.currencyCode,
        investmentWalletId: base.investment!.id,
        date: date,
      );
      Future<bool> matches(
        TransactionEntity candidate,
        AssistantEntry entry,
      ) async {
        fixture.transactions.items['candidate'] = candidate;
        return (await fixture.ledger.duplicates(
          entry,
        )).tryGetSuccess()!.isNotEmpty;
      }

      expect(await matches(record, proposal()), isTrue);
      expect(await matches(record.copyWith(amount: 101), proposal()), isFalse);
      expect(
        await matches(record.copyWith(categoryId: 'different'), proposal()),
        isFalse,
      );
      expect(
        await matches(record.copyWith(note: 'A different event'), proposal()),
        isFalse,
      );
      expect(
        await matches(
          record.copyWith(date: date.add(const Duration(minutes: 1))),
          proposal(hasTime: true),
        ),
        isFalse,
      );
      expect(
        await matches(
          record.copyWith(date: date.add(const Duration(hours: 2))),
          proposal(),
        ),
        isTrue,
      );
      expect(
        await matches(
          record.copyWith(note: ' Rent, apartment! '),
          proposal(note: 'rent apartment'),
        ),
        isTrue,
      );
    },
  );

  for (final type in AssistantOperation.assets) {
    test('$type writes nothing after cancellation', () async {
      final fixture = AssetLedgerFixture();
      final entry = (await fixture.ledger.resolve(
        request(type),
        fixture.catalog,
      )).tryGetSuccess()!;
      expect(
        (await fixture.ledger.record(
          entry,
          id: 'entry',
          canWrite: () => false,
        )).isError(),
        isTrue,
      );
      expect(fixture.transactions.items, isEmpty);
    });
  }

  test(
    'session cancellation between contribution legs rolls back the first leg',
    () async {
      final fixture = AssetLedgerFixture();
      var current = true;
      fixture.transactions.onCreate = (_) => current = false;
      final entry = (await fixture.ledger.resolve(
        request(TransactionType.investmentOut),
        fixture.catalog,
      )).tryGetSuccess()!;
      expect(
        (await fixture.ledger.record(
          entry,
          id: 'entry',
          canWrite: () => current,
        )).isError(),
        isTrue,
      );
      expect(fixture.transactions.items, isEmpty);
    },
  );

  test(
    'duplicate check distinguishes positions sharing the same category',
    () async {
      final fixture = AssetLedgerFixture();
      final entry = (await fixture.ledger.resolve(
        request(TransactionType.investmentOut),
        fixture.catalog,
      )).tryGetSuccess()!;
      final saved = (await fixture.ledger.record(
        entry,
        id: 'entry',
        canWrite: () => true,
      )).tryGetSuccess()!;
      fixture.transactions.items['entry'] = saved.copyWith(
        investmentWalletId: 'other',
      );
      expect((await fixture.ledger.duplicates(entry)).tryGetSuccess(), isEmpty);
    },
  );
}
