import 'package:cc_micro_features/export_micro_features.dart'
    show CcAssistantLauncher;
import 'package:cc_sdk_ui/export_cc_sdk_ui.dart';
import 'package:domain_features/core/contracts/guideline_provider.dart';
import 'package:domain_features/core/contracts/user_level_provider.dart';
import 'package:domain_features/core/di/di.dart';
import 'package:domain_features/core/domain/entities/user_level_status_entity.dart';
import 'package:domain_features/features/transaction/presentation/get_x/transaction_controller.dart';
import 'package:domain_features/features/transaction/presentation/widgets/transaction_tab_bar_view.dart';
// ignore: implementation_imports
import 'package:easy_localization/src/localization.dart';
// ignore: implementation_imports
import 'package:easy_localization/src/translations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart' hide Translations;
import 'package:message/export_message.dart' show CodegenLoader;

import '../../adaptive/adaptive_test_devices.dart';

void main() {
  setUpAll(() async {
    const locale = Locale('en');
    final strings = await const CodegenLoader().load('', locale);
    Localization.load(locale, translations: Translations(strings!));
  });

  testWidgets('transaction scroll extends below navigation and Assistant', (
    tester,
  ) async {
    setTestDevice(tester, CcReferenceWindows.phone);
    getIt.pushNewScope();
    getIt.registerSingleton<GuidelineProvider>(_Guideline());
    getIt.registerSingleton<UserLevelProvider>(_UserLevel());
    addTearDown(getIt.popScope);

    final navigation = CcGlassNavigationController();
    addTearDown(navigation.dispose);
    final transaction = _LockedTransactionTabs();
    await tester.pumpWidget(
      MaterialApp(
        home: CcAdaptiveNavigationScaffold(
          destinations: const [
            CcCurvedNavigationItem(
              inactiveIcon: Icons.pie_chart_outline,
              activeIcon: Icons.pie_chart,
              label: 'Allocation',
            ),
            CcCurvedNavigationItem(
              inactiveIcon: Icons.receipt_long_outlined,
              activeIcon: Icons.receipt_long,
              label: 'Transaction',
            ),
            CcCurvedNavigationItem(
              inactiveIcon: Icons.person_outline,
              activeIcon: Icons.person,
              label: 'Profile',
            ),
          ],
          currentIndex: 1,
          onSelect: (_) {},
          style: CcNavigationBarStyle.glass,
          glassController: navigation,
          body: CcAssistantLauncher(
            label: 'Open Assistant',
            onOpen: () {},
            child: DefaultTabController(
              length: 1,
              child: Builder(
                builder: (context) => TransactionTabBarView(
                  controller: transaction,
                  tabController: DefaultTabController.of(context),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final windowBottom = CcReferenceWindows.phone.size.height;
    final tabView = find.byType(TabBarView);
    final scrollView = find.descendant(
      of: tabView,
      matching: find.byType(SingleChildScrollView),
    );
    final reserved = MediaQuery.paddingOf(
      tester.element(find.byType(TransactionTabBarView)),
    ).bottom;
    expect(reserved, greaterThan(0));
    expect(tester.getBottomRight(tabView).dy, closeTo(windowBottom, 0.01));
    expect(
      tester.widget<SingleChildScrollView>(scrollView).padding,
      EdgeInsets.only(bottom: reserved),
    );

    transaction.hasKeypadOpen.value = true;
    await tester.pump();

    expect(
      tester.getBottomRight(tabView).dy,
      closeTo(windowBottom - reserved, 0.01),
    );
    expect(
      tester.widget<SingleChildScrollView>(scrollView).padding,
      EdgeInsets.zero,
    );
  });
}

class _LockedTransactionTabs extends Fake implements TransactionController {
  @override
  final selectedTabIndex = 0.obs;

  @override
  final hasKeypadOpen = false.obs;

  @override
  List<TransactionTabKind> get visibleTabs => const [
    TransactionTabKind.investment,
  ];

  @override
  bool hasTabUnlocked(TransactionTabKind kind) => false;
}

class _Guideline extends Fake implements GuidelineProvider {
  @override
  bool hasTaskCompleted(String taskId) => false;
}

class _UserLevel extends Fake implements UserLevelProvider {
  final _status = const UserLevelStatusEntity.initial().obs;

  @override
  UserLevelStatusEntity get status => _status.value;
}
