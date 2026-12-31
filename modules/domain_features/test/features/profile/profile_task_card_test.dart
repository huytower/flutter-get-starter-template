import 'package:cc_sdk_ui/export_cc_sdk_ui.dart';
import 'package:domain_features/core/contracts/guideline_provider.dart';
import 'package:domain_features/core/domain/entities/user_level_status_entity.dart';
import 'package:domain_features/features/profile/presentation/widgets/profile_task_card.dart';
import 'package:domain_features/features/profile/presentation/widgets/profile_task_guide_sheet.dart';
import 'package:domain_features/features/profile/presentation/widgets/profile_task_row.dart';
// Loads the real strings without the EasyLocalization widget and its storage.
// ignore: implementation_imports
import 'package:easy_localization/src/localization.dart';
// ignore: implementation_imports
import 'package:easy_localization/src/translations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart' hide Translations;
import 'package:lottie/lottie.dart';
import 'package:message/export_message.dart';
import 'package:theme/export_theme.dart';

import '../../adaptive/adaptive_test_devices.dart';

const _ids = [...UserLevelStatusEntity.lv1GuidelineTaskIds];

class _FakeGuideline extends Fake implements GuidelineProvider {
  final RxList<String> done = <String>[].obs;
  List<String> taskIds = _ids;

  @override
  bool get hasAvailable => true;

  @override
  List<String> get activeTaskIds => taskIds;

  @override
  List<String> get completedTasks => done;

  @override
  String? get currentTaskId =>
      _ids.where((id) => !done.contains(id)).firstOrNull;
}

void main() {
  late _FakeGuideline guideline;
  late List<String> opened;

  setUpAll(() async {
    const locale = Locale('vi');
    final strings = await const CodegenLoader().load('', locale);
    Localization.load(locale, translations: Translations(strings!));
  });

  setUp(() {
    guideline = _FakeGuideline();
    opened = [];
  });

  Future<void> pump(WidgetTester tester) => tester.pumpWidget(
    MaterialApp(
      theme: createLightTheme(AppStyle.pop),
      home: Scaffold(
        body: SingleChildScrollView(
          child: ProfileTaskCard(guideline: guideline, onOpen: opened.add),
        ),
      ),
    ),
  );

  Finder text(String value) => find.text(value, findRichText: true);

  /// Opens the steps sheet from the row on the profile page.
  Future<void> openSheet(WidgetTester tester) async {
    await tester.tap(text('Nhiệm vụ').first);
    await tester.pumpAndSettle();
  }

  void tall(WidgetTester tester) {
    tester.view.physicalSize = const Size(400, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
  }

  testWidgets('the row shows the progress and no steps', (tester) async {
    guideline.done.add('birth_year');
    await pump(tester);

    expect(text('1 / 6'), findsOneWidget);
    expect(find.byType(ProfileTaskRow), findsNothing);
  });

  testWidgets('the sheet marks done steps and sends pending ones on', (
    tester,
  ) async {
    tall(tester);
    guideline.done.add('birth_year');
    await pump(tester);
    await openSheet(tester);

    expect(find.byType(ProfileTaskRow), findsNWidgets(6));
    expect(text('Xong'), findsOneWidget);
    expect(text('Làm ngay'), findsNWidgets(5));

    await tester.tap(text('Đặt hạn mức chi'));
    await tester.pumpAndSettle();

    // The sheet closes, then the caller opens the step.
    expect(find.byType(ProfileTaskRow), findsNothing);
    expect(opened, ['budget_limit']);
  });

  testWidgets('a done step does not open anything', (tester) async {
    tall(tester);
    guideline.done.add('birth_year');
    await pump(tester);
    await openSheet(tester);

    await tester.tap(text('Chọn năm sinh'));
    await tester.pumpAndSettle();

    expect(opened, isEmpty);
    expect(find.byType(ProfileTaskRow), findsNWidgets(6));
  });

  for (final (taskId, title, asset) in [
    (
      'first_transaction',
      'Ghi khoản chi đầu tiên',
      'assets/lottie/first_expense_guide.json',
    ),
    (
      'investment',
      'Đầu tư đầu tiên',
      'assets/lottie/first_investment_guide.json',
    ),
    (
      'liability',
      'Khoản nợ đầu tiên',
      'assets/lottie/first_liability_guide.json',
    ),
  ]) {
    testWidgets('$title opens a guide before continuing', (tester) async {
      setTestDevice(tester, CcReferenceWindows.sideInsets.first);
      guideline.taskIds = [taskId];
      await pump(tester);
      await openSheet(tester);

      final guide = find.byType(ProfileTaskGuideSheet);
      final taskAction = find.descendant(
        of: find.byType(ProfileTaskRow),
        matching: text('Làm ngay'),
      );
      await tester.tap(taskAction);
      await tester.pumpAndSettle();

      expect(opened, isEmpty);
      expect(tester.widget<ProfileTaskGuideSheet>(guide).asset, asset);
      expect(
        find.descendant(of: guide, matching: find.byType(LottieBuilder)),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);

      await tester.tap(
        find.descendant(of: guide, matching: find.byType(CcCloseButton)),
      );
      await tester.pumpAndSettle();
      expect(taskAction.hitTestable(), findsOneWidget);
      expect(opened, isEmpty);

      await tester.tap(taskAction);
      await tester.pumpAndSettle();
      await tester.tap(find.descendant(of: guide, matching: text('Làm ngay')));
      await tester.pumpAndSettle();

      expect(guide, findsNothing);
      expect(find.byType(ProfileTaskRow), findsNothing);
      expect(opened, [taskId]);
    });
  }

  for (final taskId in ['investment', 'first_transaction', 'liability']) {
    testWidgets('$taskId guide plays three times with one-second pauses', (
      tester,
    ) async {
      tall(tester);
      await tester.pumpWidget(
        MaterialApp(
          theme: createLightTheme(AppStyle.pop),
          home: Scaffold(body: ProfileTaskGuideSheet.forTask(taskId)),
        ),
      );
      final lottie = tester.widget<LottieBuilder>(find.byType(LottieBuilder));
      final animation = lottie.controller! as AnimationController;
      lottie.onLoaded!(
        LottieComposition.parseJsonBytes(
          '{"v":"5.12.2","fr":60,"ip":0,"op":60.01,'
                  '"w":432,"h":940,"layers":[]}'
              .codeUnits,
        ),
      );
      await tester.pump();

      for (var play = 0; play < 3; play++) {
        await tester.pump(const Duration(milliseconds: 1001));
        expect(animation.value, 1);
        expect(animation.isAnimating, isFalse);
        await tester.pump(const Duration(milliseconds: 999));
        expect(animation.value, 1);
        await tester.pump(const Duration(milliseconds: 1));
        expect(animation.isAnimating, play < 2);
        if (play < 2) expect(animation.value, 0);
      }
      await tester.pump(const Duration(seconds: 5));
      expect(animation.value, 1);
      expect(animation.isAnimating, isFalse);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('closing the investment guide cancels a pending replay', (
    tester,
  ) async {
    tall(tester);
    await tester.pumpWidget(
      MaterialApp(
        theme: createLightTheme(AppStyle.pop),
        home: Scaffold(body: ProfileTaskGuideSheet.forTask('investment')),
      ),
    );
    final lottie = tester.widget<LottieBuilder>(find.byType(LottieBuilder));
    final animation = lottie.controller! as AnimationController;
    animation.duration = const Duration(seconds: 1);
    animation.forward();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 1001));
    expect(animation.isAnimating, isFalse);
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(seconds: 2));
    expect(tester.takeException(), isNull);
  });

  testWidgets('goes away once every step is done', (tester) async {
    await pump(tester);
    guideline.done.addAll(_ids);
    await tester.pump();

    expect(find.byType(CcSettingsGroup), findsNothing);
  });

  test('every guideline step has a row', () {
    for (final id in [..._ids, 'investment', 'liability']) {
      expect(ProfileTaskRow.tasks, contains(id));
    }
  });

  testWidgets('reduced motion prevents guide playback', (tester) async {
    tall(tester);
    await tester.pumpWidget(
      MaterialApp(
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(disableAnimations: true),
          child: child!,
        ),
        home: Scaffold(body: ProfileTaskGuideSheet.forTask('liability')),
      ),
    );
    final lottie = tester.widget<LottieBuilder>(find.byType(LottieBuilder));
    lottie.onLoaded!(
      LottieComposition.parseJsonBytes(
        '{"v":"5.12.2","fr":60,"ip":0,"op":60,"w":432,"h":940,"layers":[]}'
            .codeUnits,
      ),
    );
    await tester.pump(const Duration(seconds: 10));
    expect((lottie.controller! as AnimationController).isAnimating, isFalse);
    expect(lottie.controller!.value, 0);
  });

  group('liability guide on every window', () {
    for (final window in CcReferenceWindows.all) {
      testWidgets(window.toString(), (tester) async {
        setTestDevice(tester, window);
        await tester.pumpWidget(
          MaterialApp(
            theme: createLightTheme(AppStyle.pop),
            home: Scaffold(body: ProfileTaskGuideSheet.forTask('liability')),
          ),
        );
        await tester.pumpAndSettle();
        expect(text('Làm ngay').hitTestable(), findsOneWidget);
        expect(find.byType(CcCloseButton).hitTestable(), findsOneWidget);
        expect(tester.takeException(), isNull);
      });
    }
  });

  group('open on every window', () {
    for (final window in CcReferenceWindows.all) {
      testWidgets(window.toString(), (tester) async {
        setTestDevice(tester, window);
        await pump(tester);
        await openSheet(tester);

        expect(tester.takeException(), isNull);
      });
    }
  });
}
