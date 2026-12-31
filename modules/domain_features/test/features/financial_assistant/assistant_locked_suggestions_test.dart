import 'package:cc_micro_features/export_micro_features.dart';
import 'package:cc_sdk/export_cc_sdk.dart';
import 'package:cc_sdk_ui/export_cc_sdk_ui.dart';
import 'package:domain_features/features/financial_assistant/domain/entities/assistant_operation.dart';
import 'package:domain_features/features/financial_assistant/presentation/widgets/financial_assistant_draft_suggestions.dart';
import 'package:easy_localization/src/localization.dart';
import 'package:easy_localization/src/translations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:message/export_message.dart';
import 'package:theme/export_theme.dart';

import '../../adaptive/adaptive_test_devices.dart';
import 'asset_ledger_fixture.dart';

void main() {
  setUpAll(
    () async => Localization.load(
      const Locale('vi'),
      translations: Translations({
        ...(await const CodegenLoader().load('', const Locale('vi')))!,
        ...CcMfTranslations.mapLocales['vi']!,
      }),
    ),
  );

  for (final style in AppStyle.values) {
    for (final brightness in Brightness.values) {
      testWidgets('locked tags remain visible: $style $brightness', (
        tester,
      ) async {
        tester.view.physicalSize = const Size(320, 680);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        final fixture = AssetLedgerFixture();
        var sentCount = 0;
        late StateSetter rebuild;
        await tester.pumpWidget(
          MaterialApp(
            theme: brightness == Brightness.dark
                ? createDarkTheme(style)
                : createLightTheme(style),
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(
                context,
              ).copyWith(textScaler: const TextScaler.linear(1.6)),
              child: child!,
            ),
            home: StatefulBuilder(
              builder: (context, setState) {
                rebuild = setState;
                return CcAssistantPage(
                  title: 'Assistant',
                  intro: 'Bookkeeping',
                  speech: _Speech(),
                  state: const CcAssistantViewState(),
                  onSend: (_, _) async {
                    sentCount++;
                    return true;
                  },
                  composerOptions: CcAssistantComposerOptions(
                    gradient: LinearGradient(
                      colors: [
                        context.ccColorScheme.primary,
                        context.ccColorScheme.secondary,
                      ],
                    ),
                    foreground: context.ccColorScheme.onPrimary,
                    confirmLabel: 'Confirm',
                    stopLabel: 'Stop',
                    describeDraft:
                        FinancialAssistantDraftSuggestions(fixture.catalog, [
                          for (final type in AssistantOperation.assets)
                            (
                              label: AssistantOperation.label(type),
                              prompt: '${AssistantOperation.label(type)} ',
                            ),
                        ]).describe,
                  ),
                );
              },
            ),
          ),
        );

        for (final access in [
          (level: 1, hasVip: false),
          (level: 2, hasVip: false),
          (level: 1, hasVip: true),
          (level: 3, hasVip: false),
          (level: 1, hasVip: false),
        ]) {
          rebuild(() {
            fixture.levels.level = access.level;
            fixture.levels.hasVip = access.hasVip;
          });
          await tester.pumpAndSettle();
          tester
              .state<ScrollableState>(find.byType(Scrollable).last)
              .position
              .jumpTo(0);
          await tester.pumpAndSettle();
          for (final type in AssistantOperation.assets) {
            final label = AssistantOperation.label(type);
            final tag = find.text(label);
            await tester.scrollUntilVisible(
              tag,
              120,
              scrollable: find.byType(Scrollable).last,
            );
            await Scrollable.ensureVisible(tester.element(tag), alignment: 0.5);
            await tester.pumpAndSettle();
            final chip = tester.widget<ActionChip>(
              find.ancestor(of: tag, matching: find.byType(ActionChip)),
            );
            final hasAllowed = fixture.catalog.allowedAssetTypes.contains(type);
            final overlay = tester.widget<CcLockOverlay>(
              find.ancestor(of: tag, matching: find.byType(CcLockOverlay)),
            );
            expect(overlay.hasLocked, !hasAllowed);
            expect(chip.avatar, isNull);
            if (!hasAllowed) {
              final opacity = tester.widget<Opacity>(
                find.ancestor(of: tag, matching: find.byType(Opacity)).first,
              );
              expect(opacity.opacity, CcLockOverlay.lockedChildOpacity);
              await tester.tapAt(
                tester.getCenter(
                  find.ancestor(of: tag, matching: find.byType(CcLockOverlay)),
                ),
              );
              await tester.pumpAndSettle();
              expect(
                tester
                    .widget<TextField>(find.byType(TextField))
                    .controller!
                    .text,
                isEmpty,
              );
            }
          }
        }
        for (final window in CcReferenceWindows.all) {
          setTestDevice(tester, window);
          await tester.pumpAndSettle();
          final tag = find.text(
            AssistantOperation.label(AssistantOperation.assets.first),
          );
          await tester.scrollUntilVisible(
            tag,
            -120,
            scrollable: find.byType(Scrollable).last,
          );
          await Scrollable.ensureVisible(tester.element(tag), alignment: 0.5);
          await tester.pumpAndSettle();
          final overlay = find.ancestor(
            of: tag,
            matching: find.byType(CcLockOverlay),
          );
          expect(tester.widget<CcLockOverlay>(overlay).hasLocked, isTrue);
          expect(tester.takeException(), isNull, reason: window.name);
        }
        expect(sentCount, 0);
        expect(tester.takeException(), isNull);
      });
    }
  }
}

class _Speech extends Fake implements CcSpeechRecognizer {}
