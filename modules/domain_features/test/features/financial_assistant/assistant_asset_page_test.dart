import 'package:cc_micro_features/export_micro_features.dart';
import 'package:cc_sdk/export_cc_sdk.dart';
import 'package:domain_features/features/financial_assistant/domain/entities/assistant_operation.dart';
import 'package:domain_features/features/financial_assistant/presentation/helper/assistant_operation_style.dart';
import 'package:domain_features/features/financial_assistant/presentation/widgets/financial_assistant_draft_suggestions.dart';
import 'package:easy_localization/src/localization.dart';
import 'package:easy_localization/src/translations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:message/export_message.dart';
import 'package:theme/export_theme.dart';

import 'asset_ledger_fixture.dart';

void main() {
  setUpAll(
    () async => Localization.load(
      const Locale('vi'),
      translations: Translations({
        ...(await const CodegenLoader().load('', const Locale('vi')))!,
        ...CcMfTranslations.mapLocales['vi']!,
        'test_invest': 'Quỹ',
        'test_debt': 'Khoản vay',
      }),
    ),
  );
  for (final brightness in Brightness.values) {
    for (final type in AssistantOperation.assets) {
      testWidgets(
        '$type completes the narrow composer with large text in $brightness',
        (tester) async {
          tester.view.physicalSize = const Size(320, 680);
          tester.view.devicePixelRatio = 1;
          addTearDown(tester.view.reset);
          final fixture = AssetLedgerFixture();
          String? sent;
          await tester.pumpWidget(
            MaterialApp(
              theme: brightness == Brightness.dark
                  ? createDarkTheme()
                  : createLightTheme(),
              builder: (context, child) => MediaQuery(
                data: MediaQuery.of(
                  context,
                ).copyWith(textScaler: const TextScaler.linear(1.6)),
                child: child!,
              ),
              home: Builder(
                builder: (context) => CcAssistantPage(
                  title: 'Assistant',
                  intro: 'Bookkeeping',
                  speech: _Speech(),
                  hasFloatingNavigation: true,
                  state: const CcAssistantViewState(),
                  onSend: (text, _) async {
                    sent = text;
                    return true;
                  },
                  composerOptions: CcAssistantComposerOptions(
                    gradient: const LinearGradient(
                      colors: [Colors.blue, Colors.green],
                    ),
                    foreground: Colors.white,
                    confirmLabel: 'Confirm entry',
                    stopLabel: 'Stop',
                    describeDraft: FinancialAssistantDraftSuggestions(
                      fixture.catalog,
                      [
                        for (final op in fixture.catalog.allowedAssetTypes)
                          (
                            label: AssistantOperation.label(op),
                            prompt: '${AssistantOperation.label(op)} ',
                          ),
                      ],
                      operationColor: context.assistantOperationColor,
                    ).describe,
                    suggestionColor: (label) =>
                        context.assistantOperationColor(type),
                  ),
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();
          final tag = find.text(AssistantOperation.label(type));
          await tester.scrollUntilVisible(
            tag,
            120,
            scrollable: find.byType(Scrollable).last,
          );
          await Scrollable.ensureVisible(tester.element(tag), alignment: 0.5);
          await tester.pumpAndSettle();
          await tester.tap(tag);
          await tester.pumpAndSettle();
          expect(
            tester.widget<TextField>(find.byType(TextField)).controller!.text,
            '${AssistantOperation.label(type)} ',
          );
          await tester.enterText(
            find.byType(TextField),
            '${AssistantOperation.label(type)} 100',
          );
          await tester.pumpAndSettle();
          final asset = AssistantOperation.isInvestment(type)
              ? 'Quỹ A'
              : AssistantOperation.isBorrow(type)
              ? 'Khoản vay A'
              : 'Khoản cho vay B';
          await tester.tap(find.text(asset));
          await tester.pumpAndSettle();
          await tester.tap(find.text('Tiền mặt'));
          await tester.pumpAndSettle();
          expect(sent, isNull);
          await tester.tap(find.byTooltip('Confirm entry'));
          await tester.pumpAndSettle();
          expect(sent, contains(asset));
          expect(sent, contains('Tiền mặt'));
          expect(tester.takeException(), isNull);
        },
      );
    }
  }
}

class _Speech extends Fake implements CcSpeechRecognizer {}
