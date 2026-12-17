import 'package:domain_features/core/domain/entities/transaction_entity.dart';
import 'package:domain_features/features/financial_assistant/domain/entities/assistant_catalog.dart';
import 'package:domain_features/features/financial_assistant/domain/entities/assistant_explicit_fields.dart';
import 'package:domain_features/features/financial_assistant/domain/entities/assistant_operation.dart';
import 'package:domain_features/features/financial_assistant/domain/entities/assistant_request.dart';
import 'package:domain_features/features/financial_assistant/domain/entities/assistant_write_intent.dart';
import 'package:domain_features/features/financial_assistant/presentation/state/financial_assistant_draft.dart';
import 'package:domain_features/features/financial_assistant/presentation/widgets/financial_assistant_draft_suggestions.dart';
import 'package:domain_features/features/liability/domain/entities/liability_balance_entity.dart';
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
      translations: Translations({
        ...(await const CodegenLoader().load('', const Locale('vi')))!,
        'test_invest': 'Quỹ',
        'test_debt': 'Khoản vay',
      }),
    ),
  );

  test('all six operations appear as suggestion tags', () {
    final fixture = AssetLedgerFixture();
    final tags = FinancialAssistantDraftSuggestions(fixture.catalog, [
      for (final type in AssistantOperation.assets)
        (
          label: AssistantOperation.label(type),
          prompt: '${AssistantOperation.label(type)} ',
        ),
    ]).describe('').suggestions;
    expect(tags.length, 6);
    expect(tags.map((s) => s.label).toSet().length, 6);
  });

  test(
    'longest operation prefix keeps investment return distinct from contribute',
    () {
      for (final type in AssistantOperation.assets) {
        expect(
          AssistantOperation.prefix(
            '${AssistantOperation.label(type)} 100',
          )!.type,
          type,
        );
      }
      expect(
        AssistantOperation.prefix('Đầu tư 100')!.type,
        TransactionType.investmentOut,
      );
      expect(
        AssistantOperation.prefix('Thu lãi 100')!.type,
        TransactionType.investmentReturn,
      );
    },
  );

  for (final type in AssistantOperation.assets) {
    test(
      '$type guides amount, selected asset, then liquid wallet without sending',
      () async {
        final fixture = AssetLedgerFixture();
        final describe = FinancialAssistantDraftSuggestions(
          fixture.catalog,
          const [],
        ).describe;
        final prefix = '${AssistantOperation.label(type)} ';
        final empty = describe(prefix);
        expect(empty.progress!.filled, 0);
        expect(empty.quickValues, isNotEmpty);
        final inserted = await empty.quickValues.first.value.apply(_Context());
        expect(
          FinancialAssistantDraft(inserted!, fixture.catalog).amount,
          isNotNull,
        );
        final amount = '${prefix}100';
        final assetStep = describe(amount);
        expect(assetStep.progress!.filled, 1);
        expect(assetStep.choices, isNotEmpty);
        if (AssistantOperation.isDebt(type)) {
          expect(
            assetStep.choices.single.id,
            AssistantOperation.isBorrow(type) ? 'borrow' : 'lend',
          );
        } else {
          expect(assetStep.choices.single.id, 'fund');
        }
        final asset = (await assetStep.choices.single.selection.apply(
          _Context(),
        ))!;
        final wallets = describe(asset);
        expect(wallets.progress!.filled, 2);
        expect(wallets.choices.single.id, 'cash');
        final complete = (await wallets.choices.single.selection.apply(
          _Context(),
        ))!;
        expect(describe(complete).progress!.filled, 3);
        expect(describe(complete).replacementText, isNull);
        expect(AssistantWriteIntent.authorizes(complete), isTrue);
        final parsed = const AssistantExplicitFields().apply(
          complete,
          AssistantRequest(action: 'record', type: type),
          fixture.catalog,
        );
        expect(parsed.type, type);
        expect(parsed.amount, 100);
        expect(parsed.walletId, 'cash');
        expect(
          const AssistantExplicitFields().missing(parsed, fixture.catalog),
          isEmpty,
        );
        expect(
          parsed.withDate(assetDate).investmentWalletId,
          parsed.investmentWalletId,
        );
        expect(parsed.withDate(assetDate).liabilityId, parsed.liabilityId);
      },
    );
  }

  test(
    'missing liability catalog requires a selection and never creates a loan',
    () {
      final fixture = AssetLedgerFixture();
      final settled = AssistantCatalog(
        fixture.catalog.wallets,
        fixture.catalog.categories,
        liabilities: [],
        investments: fixture.catalog.investments,
      );
      // Missing data remains a missing selection and never creates a loan.
      final draft = FinancialAssistantDraftSuggestions(
        settled,
        const [],
      ).describe('Trả nợ 100');
      expect(draft.choices, isEmpty);
      expect(draft.progress!.filled, 1);
    },
  );

  test(
    'settlement tags disable settled loans and increase tags remain enabled',
    () {
      final fixture = AssetLedgerFixture();
      fixture.balances.items = [
        for (final item in fixture.balances.items)
          LiabilityBalanceEntity(
            liability: item.liability,
            outstandingBalance: 0,
          ),
      ];
      final describe = FinancialAssistantDraftSuggestions(
        fixture.catalog,
        const [],
      ).describe;
      for (final type in AssistantOperation.assets.where(
        AssistantOperation.isDebt,
      )) {
        final draft = describe('${AssistantOperation.label(type)} 100');
        expect(
          draft.choices.single.hasEnabled,
          !AssistantOperation.isSettlement(type),
        );
      }
    },
  );

  test(
    'ambiguous investment names never override a missing choice with an arbitrary ID',
    () {
      final fixture = AssetLedgerFixture();
      final catalog = AssistantCatalog(
        fixture.catalog.wallets,
        fixture.catalog.categories,
        investments: [
          fixture.position,
          fixture.position.copyWith(id: 'other'),
        ],
      );
      final parsed = const AssistantExplicitFields().apply(
        'Góp vốn 100 cho Quỹ A',
        const AssistantRequest(
          action: 'record',
          type: TransactionType.investmentOut,
          investmentWalletId: 'fund',
        ),
        catalog,
      );
      expect(parsed.investmentWalletId, isNull);
      expect(
        const AssistantExplicitFields().missing(parsed, catalog),
        isNotEmpty,
      );
    },
  );

  test(
    'invalid explicit asset names and opposite loan directions cannot be replaced by a model ID',
    () {
      final fixture = AssetLedgerFixture();
      final investment = const AssistantExplicitFields().apply(
        'Góp vốn 100, Khoản đầu tư: Missing',
        const AssistantRequest(
          action: 'record',
          type: TransactionType.investmentOut,
          investmentWalletId: 'fund',
        ),
        fixture.catalog,
      );
      expect(investment.investmentWalletId, isNull);
      final loan = const AssistantExplicitFields().apply(
        'Cho vay 100 Khoản vay A',
        const AssistantRequest(
          action: 'record',
          type: TransactionType.debtLend,
          liabilityId: 'lend',
        ),
        fixture.catalog,
      );
      expect(loan.liabilityId, isNull);
    },
  );

  test('lookups and refusals cannot authorize any asset write', () {
    for (final type in AssistantOperation.assets) {
      final input = '${AssistantOperation.label(type)} 100';
      expect(AssistantWriteIntent.authorizes('Kiểm tra $input'), isFalse);
      expect(AssistantWriteIntent.authorizes('Đừng ghi $input'), isFalse);
    }
  });
}

class _Context extends Fake implements BuildContext {}
