import 'package:cc_sdk_ui/export_cc_sdk_ui.dart';
import 'package:domain_features/core/domain/entities/transaction_entity.dart';
import 'package:domain_features/core/domain/entities/wallet_entity.dart';
import 'package:domain_features/features/report/presentation/widgets/report_daily_list.dart';
import 'package:domain_features/features/report/presentation/widgets/report_transaction_tile.dart';
import 'package:domain_features/features/wallet/presentation/get_x/wallet_controller.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart' hide Translations;
import 'package:message/export_message.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../adaptive/adaptive_test_devices.dart';

class _Wallets extends GetxController implements WalletController {
  @override
  final currencyCode = 'USD'.obs;
  @override
  final wallets = <WalletEntity>[].obs;
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    SharedPreferences.setMockInitialValues({});
    await EasyLocalization.ensureInitialized();
  });
  setUp(() {
    Get.testMode = true;
    Get.put<WalletController>(_Wallets());
  });
  tearDown(Get.reset);

  List<TransactionEntity> records() {
    final today = DateUtils.dateOnly(DateTime.now());
    return [
      for (var day = 0; day < 40; day++)
        TransactionEntity(
          id: 'day-$day',
          type: TransactionType.income,
          amount: 100,
          category: 'Day $day',
          date: today.subtract(Duration(days: day)),
          walletId: 'cash',
          currencyCode: 'USD',
        ),
    ];
  }

  Widget page(
    List<TransactionEntity> transactions,
    String? focus,
    ScrollController scroll,
  ) => EasyLocalization(
    supportedLocales: const [Locale('en')],
    startLocale: const Locale('en'),
    path: 'translations',
    assetLoader: const CodegenLoader(),
    child: Builder(
      builder: (context) => MaterialApp(
        locale: context.locale,
        supportedLocales: context.supportedLocales,
        localizationsDelegates: context.localizationDelegates,
        home: Scaffold(
          body: SingleChildScrollView(
            controller: scroll,
            child: ReportDailyList(
              transactions: transactions,
              includeInvestmentAndLiability: true,
              hasEditMode: false,
              focusTransactionId: focus,
            ),
          ),
        ),
      ),
    ),
  );

  for (final window in [
    CcReferenceWindows.phone,
    CcReferenceWindows.webDesktop,
  ]) {
    testWidgets(
      'focus collapses other days, scrolls and follows a new target: ${window.name}',
      (tester) async {
        setTestDevice(tester, window);
        final scroll = ScrollController();
        addTearDown(scroll.dispose);
        final transactions = records();
        await tester.pumpWidget(page(transactions, null, scroll));
        await tester.pumpAndSettle();
        expect(
          find.byType(ReportTransactionTile).evaluate().length,
          greaterThan(1),
        );

        await tester.pumpWidget(page(transactions, 'day-38', scroll));
        await tester.pumpAndSettle();
        expect(find.byType(ReportTransactionTile), findsOneWidget);
        final target = find.byType(ReportTransactionTile);
        expect(
          tester.widget<ReportTransactionTile>(target).transaction.id,
          'day-38',
        );
        expect(
          tester.widget<ReportTransactionTile>(target).hasHighlighted,
          isTrue,
        );
        expect(scroll.offset, greaterThan(0));
        final viewport = tester.getRect(find.byType(SingleChildScrollView));
        expect(tester.getRect(target).top, greaterThanOrEqualTo(viewport.top));
        expect(
          tester.getRect(target).bottom,
          lessThanOrEqualTo(viewport.bottom),
        );

        await tester.pumpWidget(page(transactions, 'day-1', scroll));
        await tester.pumpAndSettle();
        expect(find.byType(ReportTransactionTile), findsOneWidget);
        expect(
          tester.widget<ReportTransactionTile>(target).transaction.id,
          'day-1',
        );
        expect(tester.takeException(), isNull);

        await tester.pumpWidget(page(transactions, 'missing', scroll));
        await tester.pumpAndSettle();
        expect(
          find.byType(ReportTransactionTile).evaluate().length,
          greaterThan(1),
        );
        expect(
          tester
              .widgetList<ReportTransactionTile>(target)
              .any((tile) => tile.hasHighlighted),
          isFalse,
        );
      },
    );
  }
}
