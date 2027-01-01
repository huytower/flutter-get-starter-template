import 'dart:ui';

import 'package:cc_sdk_ui/export_cc_sdk_ui.dart';
import 'package:domain_features/core/domain/entities/wallet_entity.dart';
import 'package:domain_features/features/report/presentation/get_x/report_filter_type.dart';
import 'package:domain_features/features/report/presentation/widgets/report_filter_picker_sheet.dart';
import 'package:domain_features/features/wallet/presentation/helper/wallet_pop_icons.dart';
import 'package:domain_features/features/wallet/presentation/widgets/wallet_display_name.dart';
import 'package:easy_localization/src/localization.dart';
import 'package:easy_localization/src/translations.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:message/export_message.dart';
import 'package:theme/export_theme.dart';

import '../../modules/domain_features/test/adaptive/adaptive_test_devices.dart';

WalletEntity _wallet(String id, String type, {String name = ''}) =>
    WalletEntity(
      id: id,
      name: name,
      type: type,
      balance: 0,
      iconCode: Icons.account_balance.codePoint,
      createdAt: DateTime(2026),
      updatedAt: DateTime(2026),
    );

final _wallets = [
  _wallet('cash', WalletType.cash),
  _wallet('bank', WalletType.bank),
  _wallet('named-bank', WalletType.bank, name: 'VPB Master 5678'),
  _wallet('electronic', WalletType.ewallet, name: 'MoMo'),
  _wallet('emergency', WalletType.emergencyFund, name: 'Emergency fund'),
];

void main() {
  setUpAll(() async {
    final font = FontLoader('packages/theme/PlusJakartaSans')
      ..addFont(
        rootBundle.load(
          'packages/theme/assets/fonts/PlusJakartaSans-Variable.ttf',
        ),
      );
    await font.load();
  });

  for (final window in [
    ...CcReferenceWindows.all,
    const CcReferenceWindow('Duo hinge', Size(1114, 720)),
  ]) {
    for (final style in AppStyle.values) {
      testWidgets(
        'wallet labels and icons agree with forms on $window $style',
        (tester) async {
          setTestDevice(tester, window);
          Localization.load(
            const Locale('vi'),
            translations: Translations(CodegenLoader.mapLocales['vi']!),
          );
          await tester.pumpWidget(
            MaterialApp(
              theme: createLightTheme(style),
              builder: (context, child) => MediaQuery(
                data: MediaQuery.of(context).copyWith(
                  displayFeatures: window.name == 'Duo hinge'
                      ? const [
                          DisplayFeature(
                            bounds: Rect.fromLTWH(548, 0, 18, 720),
                            type: DisplayFeatureType.hinge,
                            state: DisplayFeatureState.postureFlat,
                          ),
                        ]
                      : [],
                ),
                child: child!,
              ),
              home: Scaffold(
                body: Builder(
                  builder: (context) => TextButton(
                    onPressed: () => ReportFilterPickerSheet.show(
                      context,
                      wallets: _wallets,
                      selectedWalletId: null,
                      selectedType: ReportFilterType.all,
                    ),
                    child: const Text('Open'),
                  ),
                ),
              ),
            ),
          );
          await tester.tap(find.text('Open'));
          await tester.pumpAndSettle();
          final types = tester.getRect(
            find.text('Lọc theo loại', findRichText: true),
          );
          final wallets = tester.getRect(
            find.text('Lọc theo ví', findRichText: true),
          );
          final hasColumns =
              window.size.width > window.size.height &&
              window.size.shortestSide >= 600;
          if (hasColumns) {
            expect(wallets.top, closeTo(types.top, 1));
            expect(wallets.left, greaterThan(types.right));
          } else {
            expect(wallets.top, greaterThan(types.bottom));
          }
          expect(find.text('Tiền mặt'), findsOneWidget);
          expect(find.text('Ngân hàng'), findsOneWidget);
          for (final wallet in _wallets) {
            final label = find.text(
              wallet.displayName(
                tester.element(find.byType(ReportFilterPickerSheet)),
              ),
            );
            expect(label, findsOneWidget);
            final row = find
                .ancestor(of: label, matching: find.byType(Row))
                .first;
            final icon = tester.widget<PrjStyleIcon>(
              find.descendant(of: row, matching: find.byType(PrjStyleIcon)),
            );
            expect(icon.popIcon, WalletPopIcons.of(wallet.type));
            expect((icon.child as CcIconToken).icon.codePoint, wallet.iconCode);
            expect(tester.getSize(label).width, greaterThan(0));
          }
          expect(tester.takeException(), isNull);
        },
      );
    }
  }

  testWidgets('wallet and type choices are returned independently on Done', (
    tester,
  ) async {
    Localization.load(
      const Locale('en'),
      translations: Translations(CodegenLoader.mapLocales['en']!),
    );
    ({ReportFilterType type, String? walletId})? result;
    await tester.pumpWidget(
      MaterialApp(
        theme: createLightTheme(),
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () async {
                result = await ReportFilterPickerSheet.show(
                  context,
                  wallets: _wallets,
                  selectedWalletId: 'cash',
                  selectedType: ReportFilterType.expense,
                );
              },
              child: const Text('Open'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
    expect(find.text('Cash'), findsOneWidget);
    expect(find.text('Bank'), findsOneWidget);
    await tester.ensureVisible(find.text('VPB Master 5678'));
    await tester.tap(find.text('VPB Master 5678'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Income'));
    await tester.tap(find.text('Income'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Done', findRichText: true));
    await tester.pumpAndSettle();
    expect(result, (type: ReportFilterType.income, walletId: 'named-bank'));

    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('All wallets'));
    await tester.tap(find.text('All wallets'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Done', findRichText: true));
    await tester.pumpAndSettle();
    expect(result, (type: ReportFilterType.expense, walletId: null));
    // Allow the existing tap debounce to finish after the sheet is dismissed.
    await tester.pump(const Duration(milliseconds: 600));
    expect(tester.takeException(), isNull);
  });
}
