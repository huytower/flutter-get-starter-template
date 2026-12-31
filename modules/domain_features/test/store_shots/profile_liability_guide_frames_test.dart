// PROFILE_GUIDE_FRAMES=<folder> flutter test test/store_shots/profile_liability_guide_frames_test.dart
// Captures real widgets and their hit rectangles for the liability walkthrough.
import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:app_config/data/datasources/local/box/prj_hive_opener.dart';
import 'package:cc_sdk_ui/export_cc_sdk_ui.dart';
import 'package:domain_features/core/contracts/category_change_provider.dart';
import 'package:domain_features/core/data/sync/firestore_sync_service.dart';
import 'package:domain_features/core/di/di.dart';
import 'package:domain_features/core/domain/entities/liability_entity.dart';
import 'package:domain_features/core/presentation/widgets/category/prj_category_item.dart';
import 'package:domain_features/core/quick_entry/quick_entry_intent.dart';
import 'package:domain_features/features/liability/domain/entities/liability_balance_entity.dart';
import 'package:domain_features/features/liability/presentation/get_x/add_liability_sheet_controller.dart';
import 'package:domain_features/features/liability/presentation/get_x/borrow_form_controller.dart';
import 'package:domain_features/features/liability/presentation/widgets/add_liability_sheet.dart';
import 'package:domain_features/features/transaction/presentation/get_x/transaction_controller.dart';
import 'package:domain_features/features/transaction/presentation/pages/transaction_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:internet_connection_checker_plus/internet_connection_checker_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:theme/export_theme.dart';

import 'store_shot_env.dart';

class _OfflineFirestore extends Fake implements FirestoreSyncService {}

class _CategoryChanges implements CategoryChangeProvider {
  @override
  void addChangeListener(void Function() listener) {}
  @override
  void removeChangeListener(void Function() listener) {}
}

class _OfflineConnection extends Fake implements InternetConnection {
  @override
  Stream<InternetStatus> get onStatusChange => const Stream.empty();
  @override
  Future<bool> get hasInternetAccess async => false;
}

void main() {
  final output = Platform.environment['PROFILE_GUIDE_FRAMES'];

  testWidgets('capture liability walkthrough', (tester) async {
    await tester.runAsync(() async {
      await loadStoreShotFonts();
      await loadEnglish();
      PrjHiveOpener.configure(List<int>.filled(32, 7));
      await startStoreShotApp();
      await getIt.unregister<InternetConnection>();
      getIt.registerSingleton<InternetConnection>(_OfflineConnection());
      await getIt.unregister<FirestoreSyncService>();
      getIt.registerSingleton<FirestoreSyncService>(_OfflineFirestore());
      getIt.registerSingleton<SharedPreferences>(
        await SharedPreferences.getInstance(),
      );
      getIt.registerSingleton<String>('profile-guide-test');
      getIt.registerSingleton<CategoryChangeProvider>(_CategoryChanges());
      Directory(output!).createSync(recursive: true);
    });
    tester.view.physicalSize = const Size(392, 780);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final navigator = GlobalKey<NavigatorState>();
    await tester.pumpWidget(
      MaterialApp(
        navigatorKey: navigator,
        debugShowCheckedModeBanner: false,
        theme: createLightTheme(AppStyle.pop),
        home: const TransactionPage(),
        builder: (context, child) => DefaultAssetBundle(
          bundle: StoreShotAssetBundle(),
          child: RepaintBoundary(key: const Key('guide-frame'), child: child!),
        ),
      ),
    );

    Future<void> settle() async {
      for (var i = 0; i < 5; i++) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 100)),
        );
        await tester.pump(const Duration(milliseconds: 300));
      }
      expect(tester.takeException(), isNull);
    }

    final targets = <String, List<double>>{};
    void target(String name, Finder finder) {
      final rect = tester.getRect(finder);
      targets[name] = [rect.left, rect.top, rect.width, rect.height];
    }

    Future<void> capture(String name, {VoidCallback? prepare}) async {
      await settle();
      prepare?.call();
      await tester.pump();
      await tester.runAsync(() async {
        final boundary = tester.renderObject<RenderRepaintBoundary>(
          find.byKey(const Key('guide-frame')),
        );
        final image = await boundary.toImage(pixelRatio: 1);
        final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
        File('$output/$name.png').writeAsBytesSync(bytes!.buffer.asUint8List());
        image.dispose();
      });
    }

    await settle();
    Get.find<TransactionController>().switchToTabForIntent(
      QuickEntryIntent.debt,
    );
    await settle();
    final context = navigator.currentState!.overlay!.context;
    AddLiabilitySheet.show(context);
    await settle();
    target('category', find.byType(PrjCategoryItem).first);
    target('name', find.byType(TextField).last);
    target(
      'save',
      find.descendant(
        of: find.byType(CcSaveButton),
        matching: find.byType(ElevatedButton),
      ),
    );
    await capture('liability_form');

    await tester.enterText(find.byType(TextField).last, 'Personal loan');
    FocusManager.instance.primaryFocus?.unfocus();
    await capture('liability_named');

    final category = Get.find<AddLiabilitySheetController>()
        .selectedLiabilityCategory
        .value!;
    navigator.currentState!.pop();
    await settle();
    // Stage the presentation state; this generator does not test saving money.
    final now = DateTime(2026, 12, 31);
    final balance = LiabilityBalanceEntity(
      outstandingBalance: 0,
      liability: LiabilityEntity(
        id: 'guide-loan',
        direction: LiabilityDirection.borrow,
        principalAmount: 0,
        categoryId: category.id,
        categoryLabel: 'Personal loan',
        categoryIconCode: category.iconCode,
        categoryIconFamily: category.iconFamily,
        walletId: 'wallet_cash',
        repaymentMethod: LiabilityRepaymentMethod.lumpSum,
        finalDueDate: DateTime(2027, 1, 31),
        createdAt: now,
        updatedAt: now,
        currencyCode: 'USD',
      ),
    );
    final form = Get.find<BorrowFormController>();
    await capture(
      'liability_ready',
      prepare: () {
        form.mergedItems.assignAll([balance]);
        form.liabilityBalances.assignAll([balance]);
        form.hasLoadingMerged.value = false;
        form.selectedCategory.value = category;
        form.selectedLiabilityId.value = balance.liability.id;
        form.amountStr.value = '50';
        form.selectedWalletId.value = 'wallet_cash';
        expect(form.canSubmit, isTrue);
      },
    );
    target(
      'record',
      find.descendant(
        of: find.byType(CcSubmitButton).last,
        matching: find.byType(ElevatedButton),
      ),
    );
    await tester.runAsync(() async {
      File('$output/targets.json').writeAsStringSync(jsonEncode(targets));
    });
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(seconds: 1));
    Get.reset();
    await getIt.reset();
  }, skip: output == null);
}
