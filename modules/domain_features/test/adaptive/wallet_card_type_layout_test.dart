import 'package:cc_sdk_ui/export_cc_sdk_ui.dart';
import 'package:domain_features/core/domain/entities/wallet_entity.dart';
import 'package:domain_features/core/presentation/widgets/prj_suggested_name_field.dart';
import 'package:domain_features/features/wallet/presentation/widgets/prj_wallet_item.dart';
import 'package:domain_features/features/wallet/presentation/widgets/wallet_card_badge.dart';
import 'package:domain_features/features/wallet/presentation/widgets/wallet_card_type_selector.dart';
import 'package:domain_features/features/wallet/presentation/widgets/wallet_strip_card.dart';
import 'package:easy_localization/src/localization.dart';
import 'package:easy_localization/src/translations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:theme/export_theme.dart';

import 'adaptive_test_devices.dart';

void main() {
  setUp(() {
    Localization.load(
      const Locale('en'),
      translations: Translations({
        'wallet': {
          'card_debit': 'Debit',
          'card_credit': 'Credit',
          'cash': 'Cash',
        },
        'validation': {'max_length_reached': 'Maximum {count} characters'},
        'common': {'name_suggestion_hint': 'Wallet Name'},
      }),
    );
  });

  for (final window in CcReferenceWindows.all) {
    for (final style in AppStyle.values) {
      testWidgets('bank badge and name choices ${window.name} ${style.name}', (
        tester,
      ) async {
        setTestDevice(tester, window);
        final controller = TextEditingController();
        addTearDown(controller.dispose);
        var selected = WalletCardType.none;
        final now = DateTime(2026);
        final wallets = [
          for (final type in [WalletType.cash, WalletType.bank])
            WalletEntity(
              id: '${type}-${selected.index}-${now.microsecond}',
              name: 'Cash',
              balance: 100,
              iconCode: Icons.account_balance.codePoint,
              type: type,
              createdAt: now,
              updatedAt: now,
              cardType: type == WalletType.bank
                  ? WalletCardType.credit
                  : WalletCardType.debit,
            ),
        ];
        wallets.add(
          wallets.last.copyWith(id: 'bank-none', cardType: WalletCardType.none),
        );
        await tester.pumpWidget(
          MaterialApp(
            theme: style == AppStyle.pop
                ? createDarkTheme(style)
                : createLightTheme(style),
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(context).copyWith(
                textScaler: TextScaler.linear(style == AppStyle.pop ? 1.6 : 1),
              ),
              child: child!,
            ),
            home: Scaffold(
              body: SafeArea(
                child: SingleChildScrollView(
                  child: CcMaxWidth.content(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: StatefulBuilder(
                        builder: (context, setState) => Column(
                          children: [
                            WalletStripCard(
                              wallets: wallets,
                              onWalletSelected: (_) {},
                            ),
                            PrjSuggestedNameField(
                              controller: controller,
                              labelText: 'Wallet Name',
                              maxLength: 20,
                              suggestions: const [
                                CcQuickValue(
                                  label: 'VCB salary',
                                  value: 'VCB salary',
                                ),
                              ],
                              trailing: WalletCardTypeSelector(
                                value: selected,
                                onChanged: (value) =>
                                    setState(() => selected = value),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        final debit = find.byKey(const ValueKey(WalletCardType.debit));
        final credit = find.byKey(const ValueKey(WalletCardType.credit));
        expect(
          tester.getCenter(debit).dy,
          lessThan(tester.getCenter(credit).dy),
        );
        expect(tester.getRect(debit).left, tester.getRect(credit).left);
        expect(tester.getSize(debit).width, tester.getSize(credit).width);
        expect(tester.getSize(debit).height, tester.getSize(credit).height);
        expect(find.byType(WalletCardBadge), findsOneWidget);
        final badge = tester.getRect(find.byType(WalletCardBadge));
        final bankItem = find.ancestor(
          of: find.byType(WalletCardBadge),
          matching: find.byType(PrjWalletItem),
        );
        final icon = find.descendant(
          of: bankItem,
          matching: find.byType(PrjStyleIcon),
        );
        expect(badge.top - tester.getRect(icon).bottom, greaterThan(0));
        expect(badge.bottom, lessThan(tester.getRect(bankItem).bottom));
        final input = tester.getRect(find.byType(TextField));
        final choices = tester.getRect(find.byType(WalletCardTypeSelector));
        expect(choices.top, closeTo(input.top, 0.1));
        expect(choices.bottom, closeTo(input.bottom, 0.1));
        expect(choices.height, closeTo(input.height, 0.1));
        for (final option in [debit, credit]) {
          final button = tester.widget<TextButton>(option);
          expect(button.style?.side?.resolve({}), isNull);
          expect(button.style?.backgroundColor?.resolve({}), isNull);
        }
        await tester.ensureVisible(credit);
        await tester.tap(credit);
        await tester.pumpAndSettle();
        expect(selected, WalletCardType.credit);
        final selector = tester.widget<WalletCardTypeSelector>(
          find.byType(WalletCardTypeSelector),
        );
        expect(selector.value, WalletCardType.credit);
        await tester.tap(credit);
        await tester.pumpAndSettle();
        expect(selected, WalletCardType.none);
        expect(
          tester
              .widgetList<CcPackCheckbox>(find.byType(CcPackCheckbox))
              .where((box) => box.value),
          isEmpty,
        );
        await tester.tap(debit);
        await tester.pumpAndSettle();
        expect(selected, WalletCardType.debit);
        await tester.tap(credit);
        await tester.pumpAndSettle();
        expect(selected, WalletCardType.credit);
        expect(
          tester
              .widgetList<CcPackCheckbox>(find.byType(CcPackCheckbox))
              .where((box) => box.value),
          hasLength(1),
        );
        await tester.ensureVisible(
          find.byKey(const ValueKey('chip_VCB salary')),
        );
        await tester.tap(find.byKey(const ValueKey('chip_VCB salary')));
        await tester.pumpAndSettle();
        expect(controller.text, 'VCB salary');
        expect(tester.takeException(), isNull);
      });
    }
  }
}
