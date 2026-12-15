import 'package:domain_features/core/domain/entities/category_entity.dart';
import 'package:domain_features/core/domain/entities/wallet_entity.dart';
import 'package:domain_features/features/financial_assistant/domain/entities/assistant_catalog.dart';
import 'package:domain_features/features/financial_assistant/presentation/widgets/financial_assistant_draft_suggestions.dart';
import 'package:easy_localization/src/localization.dart';
import 'package:easy_localization/src/translations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:message/export_message.dart';

void main() {
  setUpAll(() async {
    const locale = Locale('vi');
    Localization.load(
      locale,
      translations: Translations({
        ...(await const CodegenLoader().load('', locale))!,
        'test_food': 'Ăn uống',
      }),
    );
  });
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
    expect(amount.statusAction, isNotNull);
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
      suggestions.describe(category).suggestions.map((s) => s.label),
      contains('Tiền mặt'),
    );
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
