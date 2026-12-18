import 'package:domain_features/core/constant/currency_constants.dart';
import 'package:domain_features/core/domain/entities/category_entity.dart';
import 'package:domain_features/core/domain/entities/wallet_entity.dart';
import 'package:domain_features/features/financial_assistant/domain/entities/assistant_amount.dart';
import 'package:domain_features/features/financial_assistant/domain/entities/assistant_catalog.dart';
import 'package:domain_features/features/financial_assistant/presentation/widgets/financial_assistant_draft_suggestions.dart';
import 'package:easy_localization/src/localization.dart';
import 'package:easy_localization/src/translations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:message/export_message.dart';

class FakeBuildContext extends Fake implements BuildContext {}

void main() {
  test('Chip abbreviations keep their value', () {
    expect(AssistantAmount.parsePrefix('100K'), 100000);
    expect(AssistantAmount.parsePrefix('1M'), 1000000);
    expect(AssistantAmount.parsePrefix('1,5tr'), 1500000);
    expect(AssistantAmount.parsePrefix('85.000'), 85000);
    expect(AssistantAmount.parsePrefix('1,5'), isNull);
  });

  setUpAll(() async {
    const locale = Locale('vi');
    Localization.load(
      locale,
      translations: Translations({
        ...(await const CodegenLoader().load('', locale))!,
        'test_food': 'Ăn uống',
        'test_allowance': 'Tiền trợ cấp',
      }),
    );
  });
  test(
    'natural income keeps its original sentence and describes the fields',
    () async {
      final now = DateTime.now();
      final catalog = AssistantCatalog(
        [
          WalletEntity(
            id: 'bank',
            name: 'Ngân hàng',
            balance: 0,
            iconCode: 0,
            type: WalletType.bank,
            createdAt: now,
            updatedAt: now,
          ),
        ],
        const [
          CategoryEntity(
            id: 'allowance',
            nameKey: 'test_allowance',
            iconCode: 0,
            groupId: 'income',
            type: CategoryType.income,
          ),
        ],
      );
      final describe = FinancialAssistantDraftSuggestions(
        catalog,
        const [],
      ).describe;
      final context = FakeBuildContext();
      final categoryStep = describe('Nhận 200K');
      final withCategory = await categoryStep.suggestions.single.apply(context);
      expect(withCategory, 'Nhận 200K Tiền trợ cấp');
      final walletStep = describe(withCategory!);
      final withWallet = await walletStep.choices.single.selection.apply(
        context,
      );
      expect(withWallet, 'Nhận 200K Tiền trợ cấp vào ví Ngân hàng');
      expect(describe(withWallet!).progress!.filled, 3);
      expect(
        describe(
          'Nhận 200K, Danh mục: Tiền trợ cấp, Ví: Ngân hàng',
        ).progress!.filled,
        3,
      );
      const text = 'Nhận 200K tiền trợ cấp vào ví Ngân hàng.';
      final draft = describe(text);
      expect(draft.progress!.filled, draft.progress!.total);
      expect(draft.replacementText, isNull);
      expect(describe('Nhận ').progress!.label, 'Số tiền bao nhiêu?');
      expect(describe('Nhận 200K').progress!.label, 'Danh mục?');
    },
  );

  test('Questions follow amount, category and wallet in one draft', () {
    final now = DateTime.now();
    WalletEntity wallet(String id, String name, String type) => WalletEntity(
      id: id,
      name: name,
      balance: 900000,
      iconCode: 0,
      type: type,
      createdAt: now,
      updatedAt: now,
    );
    final catalog = AssistantCatalog(
      [
        wallet('cash', '', WalletType.cash),
        wallet('bank', 'tcb777', WalletType.bank),
      ],
      const [
        CategoryEntity(
          id: 'food',
          nameKey: 'test_food',
          iconCode: 0,
          groupId: 'daily',
        ),
      ],
    );
    final suggestions = FinancialAssistantDraftSuggestions(catalog, const []);
    const prefix = 'Ghi khoản chi số tiền là';
    final amount = suggestions.describe(prefix);
    expect(amount.progress!.label, 'Số tiền bao nhiêu?');
    expect(amount.statusAction, isNull);
    expect(amount.statusLabel, isNotNull);
    final editLabels = ['Đổi ví', 'Đổi ngày', 'Bổ sung ghi chú'];
    for (final text in [
      '',
      prefix,
      '$prefix 85k',
      '$prefix 85k, danh mục: ăn uống',
    ]) {
      final labels = suggestions.describe(text).suggestions.map((s) => s.label);
      expect(labels.any(editLabels.contains), isFalse);
    }
    for (final value in ['85k', '85.000']) {
      expect(
        suggestions.describe('$prefix $value').progress!.label,
        'Danh mục?',
      );
    }
    const category = '$prefix 85k, danh mục: ăn uống';
    expect(suggestions.describe(category).progress!.label, 'Ví tiền nào?');
    expect(
      suggestions.describe(category).choices.map((s) => s.label),
      contains('Tiền mặt'),
    );
    final funded = AssistantCatalog(
      catalog.wallets,
      catalog.categories,
      balances: {'cash': 20000, 'bank': 300000},
      spendable: {'cash': 20000, 'bank': 300000},
      balanceCurrency: CurrencyConstants.currentPrimaryCurrency,
    );
    final fundedSuggestions = FinancialAssistantDraftSuggestions(
      funded,
      const [],
    );
    final draft = fundedSuggestions.describe(category);
    expect(draft.choices.first.hasEnabled, isFalse);
    expect(draft.choices.last.hasEnabled, isTrue);
    expect(draft.replacementText, contains('tcb777'));
    final exact = fundedSuggestions.describe('Ghi chi 20K, danh mục: ăn uống');
    expect(exact.choices.every((choice) => choice.hasEnabled), isTrue);
    expect(exact.replacementText, isNull);
    final unknown = FinancialAssistantDraftSuggestions(
      AssistantCatalog(catalog.wallets, catalog.categories),
      const [],
    ).describe(category);
    expect(unknown.replacementText, isNull);
    final poor = FinancialAssistantDraftSuggestions(
      AssistantCatalog(
        catalog.wallets,
        catalog.categories,
        spendable: {'cash': 0, 'bank': 0},
        balanceCurrency: CurrencyConstants.currentPrimaryCurrency,
      ),
      const [],
    ).describe(category);
    expect(poor.choices.every((choice) => !choice.hasEnabled), isTrue);
    expect(poor.replacementText, isNull);
    for (final ending in ['bằng tiền mặt', 'bằng tài khoản tcb777']) {
      final ready = suggestions.describe('$category, $ending');
      expect(ready.progress!.filled, 3);
      expect(ready.progress!.label, 'Đủ thông tin');
      expect(ready.statusAction, isNull);
      expect(ready.suggestions.length, 3);
      expect(ready.suggestions.where((s) => s.icon != null).length, 3);
    }
  });
}
