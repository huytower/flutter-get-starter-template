import 'dart:io';

import 'package:domain_features/features/financial_assistant/domain/entities/assistant_catalog.dart';
import 'package:domain_features/features/financial_assistant/domain/entities/assistant_explicit_fields.dart';
import 'package:domain_features/features/financial_assistant/domain/entities/assistant_request.dart';
import 'package:domain_features/features/financial_assistant/presentation/widgets/financial_assistant_lookup_suggestions.dart';
import 'package:easy_localization/src/localization.dart';
import 'package:easy_localization/src/translations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lottie/lottie.dart';
import 'package:message/export_message.dart';

void main() {
  testWidgets('lookup requires date, type and category before ready', (
    tester,
  ) async {
    final strings = await const CodegenLoader().load('', const Locale('en'));
    Localization.load(const Locale('en'), translations: Translations(strings!));
    const lookup = FinancialAssistantLookupSuggestions(
      AssistantCatalog([], []),
    );
    var text = strings['assistant']['lookup_template'] as String;
    late BuildContext context;
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (value) {
            context = value;
            return const SizedBox();
          },
        ),
      ),
    );
    var draft = lookup.describe(text);
    expect(draft.progress!.filled, 0);
    expect(draft.suggestions.length, lessThanOrEqualTo(5));
    text = (await draft.suggestions.first.apply(context))!;
    draft = lookup.describe(text);
    expect(draft.progress!.filled, 1);
    text = (await draft.suggestions.first.apply(context))!;
    draft = lookup.describe(text);
    expect(draft.progress!.filled, 2);
    text = (await draft.suggestions.first.apply(context))!;
    expect(lookup.describe(text).progress!.filled, 3);
  });

  test(
    'whole book clears an inferred date and all categories clears category',
    () async {
      final strings = await const CodegenLoader().load('', const Locale('en'));
      Localization.load(
        const Locale('en'),
        translations: Translations(strings!),
      );
      final result = const AssistantExplicitFields().apply(
        'Find income 200 from VCB salary, ${strings['assistant']['whole_book']}, Category: ${strings['lookup_all_categories']}',
        AssistantRequest(
          action: 'record',
          type: 'income',
          amount: 200,
          walletId: 'vcb',
          categoryId: 'salary',
          date: DateTime(2026, 12, 19),
          hasTime: true,
          note: 'inferred',
        ),
        const AssistantCatalog([], []),
      );
      expect(result.action, 'lookup');
      expect(result.date, isNull);
      expect(result.categoryId, isNull);
      expect(result.hasTime, isFalse);
      expect(result.note, isNull);
      expect(result.amount, 200);
      expect(result.walletId, 'vcb');
    },
  );

  test('today lookup keeps the explicit date, amount and wallet', () async {
    final result = const AssistantExplicitFields().apply(
      'Check today expense 85000 from Cash',
      AssistantRequest(
        action: 'lookup',
        type: 'expense',
        amount: 85000,
        walletId: 'cash',
        date: DateTime(2026, 12, 19),
      ),
      const AssistantCatalog([], []),
    );
    expect(result.date, DateTime(2026, 12, 19));
    expect(result.type, 'expense');
    expect(result.amount, 85000);
    expect(result.walletId, 'cash');
  });

  test('lookup guide is a valid Lottie with both query walkthroughs', () async {
    final bytes = await File(
      '../../assets/lottie/assistant_lookup_guide.json',
    ).readAsBytes();
    final composition = await LottieComposition.fromBytes(bytes);
    expect(composition.bounds.width, 432);
    expect(composition.duration.inSeconds, 32);
  });
}
