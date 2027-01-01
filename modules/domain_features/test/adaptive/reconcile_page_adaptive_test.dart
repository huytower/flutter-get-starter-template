// The reconciliation page on the shared window matrix (phones, flip cover with
// a side cutout, foldables, tablets, landscape): nothing overflows, and the
// screen is written to a PNG so it can be looked at.
import 'dart:io';
import 'dart:ui' as ui;

import 'package:cc_sdk_ui/export_cc_sdk_ui.dart';
import 'package:domain_features/core/contracts/user_level_provider.dart';
import 'package:domain_features/core/domain/entities/wallet_entity.dart';
import 'package:domain_features/features/reconciliation/domain/entities/reconciliation_availability_entity.dart';
import 'package:domain_features/features/reconciliation/presentation/actions/reconciliation_record_actions.dart';
import 'package:domain_features/features/reconciliation/presentation/get_x/reconciliation_controller.dart';
import 'package:domain_features/features/reconciliation/presentation/pages/reconcile_page.dart';
import 'package:domain_features/features/reconciliation/presentation/widgets/reconciliation_floating_card.dart';
import 'package:domain_features/features/reconciliation/presentation/widgets/wallet_reconcile_tile.dart';
import 'package:domain_features/features/wallet/domain/entities/wallet_balance_entity.dart';
import 'package:domain_features/features/wallet/domain/repositories/wallet_repository.dart';
import 'package:domain_features/features/wallet/domain/services/emergency_fund_access.dart';
import 'package:domain_features/features/wallet/domain/services/wallet_ledger.dart';
import 'package:domain_features/features/wallet/domain/usecases/get_wallet_balances_usecase.dart';
import 'package:domain_features/features/wallet/domain/usecases/load_wallet_overview_usecase.dart';
import 'package:domain_features/features/wallet/presentation/get_x/wallet_change_effects.dart';
import 'package:domain_features/features/wallet/presentation/get_x/wallet_controller.dart';
// ignore: implementation_imports
import 'package:easy_localization/src/localization.dart';
// ignore: implementation_imports
import 'package:easy_localization/src/translations.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart' hide Translations;
import 'package:message/export_message.dart';
import 'package:theme/core/helper/theme_helper.dart';

import 'adaptive_test_devices.dart';

class _NoBalances implements GetWalletBalancesUseCase {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _NoRecords implements ReconciliationRecordActions {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _NoUserLevel implements UserLevelProvider {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _NoWallets implements WalletRepository {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _NoOverview implements LoadWalletOverviewUseCase {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _NoLedger implements WalletLedger {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _NoEmergencyFund implements EmergencyFundAccess {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _NoEffects implements WalletChangeEffects {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeWalletController extends WalletController {
  _FakeWalletController()
    : super(
        _NoWallets(),
        _NoOverview(),
        _NoLedger(),
        _NoEmergencyFund(),
        _NoEffects(),
      );

  @override
  // ignore: must_call_super
  void onInit() {}

  @override
  // ignore: must_call_super
  void onReady() {}
}

class _FakeController extends ReconciliationController {
  _FakeController() : super(_NoBalances(), _NoRecords(), _NoUserLevel());

  @override
  // ignore: must_call_super
  void onInit() => layoutStatus.value = CcLayoutStatus.success;

  @override
  // ignore: must_call_super
  void onReady() {}
}

WalletBalanceEntity _balance(String id, String type, String name, int book) =>
    WalletBalanceEntity(
      wallet: WalletEntity(
        id: id,
        name: name,
        balance: book,
        iconCode: 0,
        type: type,
        createdAt: DateTime(2026),
        updatedAt: DateTime(2026),
      ),
      bookBalance: book,
    );

/// The test font (Ahem) draws every glyph as a wide box, which both hides the
/// text and over-reports overflow. When the Flutter SDK ships Roboto and the
/// Material icons, use them so widths are close to the real ones.
Future<void> _loadRealFonts() async {
  final root = Platform.environment['FLUTTER_ROOT'];
  if (root == null) return;
  final dir = '$root/bin/cache/artifacts/material_fonts';
  // CI caches may not ship these fonts; the tests then run with the test font.
  const fontFiles = [
    'roboto-regular.ttf',
    'roboto-bold.ttf',
    'materialicons-regular.otf',
  ];
  if (!fontFiles.every((name) => File('$dir/$name').existsSync())) return;
  Future<ByteData> bytes(String name) async =>
      ByteData.sublistView(await File('$dir/$name').readAsBytes());
  final roboto = FontLoader('Roboto')
    ..addFont(bytes('roboto-regular.ttf'))
    ..addFont(bytes('roboto-bold.ttf'));
  final icons = FontLoader('MaterialIcons')
    ..addFont(bytes('materialicons-regular.otf'));
  await roboto.load();
  await icons.load();
}

void main() {
  final shotsDir = Platform.environment['RECONCILE_SHOTS'];

  final windows = {
    for (final window in CcReferenceWindows.all) window.name: window,
  };

  setUpAll(() async {
    // Keep layout checks deterministic with the wider test font. Real fonts
    // are only needed for optional screenshots.
    if (shotsDir != null) await _loadRealFonts();
    const locale = Locale('vi');
    final strings = await const CodegenLoader().load('', locale);
    Localization.load(locale, translations: Translations(strings!));
  });

  for (final MapEntry(key: name, value: window) in windows.entries) {
    for (final hasKeypad in [false, true]) {
      testWidgets('reconcile $name${hasKeypad ? ' + keypad' : ''}', (
        tester,
      ) async {
        final controller = _FakeController();
        Get.put<ReconciliationController>(controller);
        Get.put<WalletController>(_FakeWalletController());
        addTearDown(Get.reset);

        controller.cycle.value = ReconciliationAvailabilityEntity(
          cycleStart: DateTime.utc(2026, 11, 30),
          cycleEnd: DateTime.utc(2026, 12, 6),
        );
        controller.balances.assignAll([
          _balance('a', WalletType.cash, '', 0),
          _balance('b', WalletType.bank, 'TCB 1234', 1000000),
          _balance('c', WalletType.bank, 'VCB lương', 2000000),
          _balance('d', WalletType.ewallet, 'ShopeePay', 5000000),
        ]);
        controller.systemTotal.value = 8000000;
        controller.setActual('a', 0);
        controller.setActual('b', 900000);
        if (hasKeypad) controller.startEditing('c');

        setTestDevice(tester, window);
        await tester.pumpWidget(
          MaterialApp(
            debugShowCheckedModeBanner: false,
            theme: _theme(),
            home: const RepaintBoundary(
              key: Key('shot'),
              child: ReconcilePage(),
            ),
          ),
        );
        await tester.pumpAndSettle();
        if (shotsDir != null) {
          await tester.runAsync(() async {
            final boundary =
                tester.renderObject(find.byKey(const Key('shot')))
                    as RenderRepaintBoundary;
            final image = await boundary.toImage(pixelRatio: 1);
            final bytes = await image.toByteData(
              format: ui.ImageByteFormat.png,
            );
            File(
              '$shotsDir/${name}${hasKeypad ? '_keypad' : ''}.png',
            ).writeAsBytesSync(bytes!.buffer.asUint8List());
          });
        }

        expect(tester.takeException(), isNull);
        // A short phone window can give the entire body to the keypad.
        if (hasKeypad) return;
        final tileFinder = find.byType(WalletReconcileTile);
        final tileContext = tester.element(tileFinder.first);
        if (CcTwoColumn.shouldUse(tileContext)) {
          final first = tester.getRect(tileFinder.at(0));
          final hasTwoWallets =
              tester.getRect(tileFinder.at(1)).top == first.top;
          final last = hasTwoWallets ? tester.getRect(tileFinder.at(1)) : first;
          final rowBottom = first.bottom > last.bottom
              ? first.bottom
              : last.bottom;
          final gap = tileContext.respPadding(CcPaddingParams.SPACE_MD);
          final rowCenter = (first.top + rowBottom - gap) / 2;
          expect(
            tester.getCenter(find.byType(ReconciliationFloatingCard)).dy,
            closeTo(rowCenter, 1),
            reason: 'Totals must be centered beside the first wallet row',
          );
        }
        final card = tester.widget<Container>(
          find
              .descendant(
                of: tileFinder.first,
                matching: find.byWidgetPredicate(
                  (widget) =>
                      widget is Container &&
                      widget.decoration is BoxDecoration &&
                      (widget.decoration as BoxDecoration).border != null,
                ),
              )
              .first,
        );
        expect(
          (card.decoration as BoxDecoration).border,
          tileContext.borderSubtle,
        );
      });
    }
  }
}

ThemeData _theme() {
  final base = createLightTheme();
  return base.copyWith(
    textTheme: base.textTheme.apply(fontFamily: 'Roboto'),
    primaryTextTheme: base.primaryTextTheme.apply(fontFamily: 'Roboto'),
  );
}
