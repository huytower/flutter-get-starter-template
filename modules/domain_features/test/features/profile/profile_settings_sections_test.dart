import 'dart:convert';
import 'dart:io';

import 'package:cc_sdk_ui/export_cc_sdk_ui.dart';
import 'package:domain_features/core/contracts/guideline_provider.dart';
import 'package:domain_features/features/guideline/export_guideline.dart';
import 'package:domain_features/features/profile/data/datasources/local/profile_group_preference_datasource.dart';
import 'package:domain_features/features/profile/domain/entities/profile_settings_entity.dart';
import 'package:domain_features/features/profile/domain/entities/profile_settings_group.dart';
import 'package:domain_features/features/profile/presentation/get_x/profile_controller.dart';
import 'package:domain_features/features/profile/presentation/get_x/profile_groups_controller.dart';
import 'package:domain_features/features/profile/presentation/widgets/profile_help_sheet.dart';
import 'package:domain_features/features/profile/presentation/widgets/profile_settings_sections.dart';
// Loads the real strings without the EasyLocalization widget and its storage.
// ignore: implementation_imports
import 'package:easy_localization/src/localization.dart';
// ignore: implementation_imports
import 'package:easy_localization/src/translations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart' hide Translations;
import 'package:message/export_message.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:theme/export_theme.dart';

import '../../adaptive/adaptive_test_devices.dart';

class _FakeGuideline extends Fake implements GuidelineProvider {
  final RxnString active = RxnString();

  @override
  bool hasTaskActive(String taskId) => active.value == taskId;

  @override
  String get bannerDescription => 'next step';

  final RxBool hidden = false.obs;

  @override
  bool get hasDescriptionHidden => hidden.value;

  @override
  set hasDescriptionHidden(bool value) => hidden.value = value;

  @override
  Color get currentColor => const Color(0xFF7C3AED);
}

/// Only what the rows read while building.
class _FakeProfileController extends Fake implements ProfileController {
  @override
  bool get hasLoggedIn => true;
  @override
  final _FakeGuideline guideline = _FakeGuideline();

  @override
  final Rx<ProfileSettingsEntity> settings = const ProfileSettingsEntity().obs;

  @override
  final RxBool aiSharingEnabled = false.obs;

  @override
  String get weeklyAuditDayName =>
      settings.value.weeklyAuditDayIndex < 0 ? '' : 'Chủ nhật';

  @override
  String currentLanguageName(BuildContext context) => 'Tiếng Việt';

  int openedTerms = 0;

  @override
  void navigateToTerms(BuildContext context) => openedTerms++;

  @override
  final ThemeProvider theme = ThemeProvider(
    _FakeThemeModeStore(),
    _StandardStyleStore(),
  );
}

class _StandardStyleStore extends Fake implements AppStyleStore {
  @override
  AppStyle read() => AppStyle.standard;
}

class _FakeThemeModeStore implements ThemeModeStore {
  @override
  ThemeMode read() => ThemeMode.light;

  @override
  Future<void> write(ThemeMode mode) async {}
}

void main() {
  const savedKey = 'profile_collapsed_groups';
  const rows = {
    'Thiết lập cá nhân': [
      'Cài đặt danh mục',
      'Năm sinh',
      'Ngày kiểm tra hàng tuần',
    ],
    'Tính năng & dữ liệu': [
      'Mở khóa Đầu tư, Vay nợ, AI (thử nghiệm)',
      'Chia sẻ dữ liệu với AI',
    ],
    'Tùy chỉnh ứng dụng': ['Đơn vị tiền tệ', 'Giao diện', 'Nhắc nhở'],
  };
  late _FakeProfileController controller;

  setUpAll(() async {
    const locale = Locale('vi');
    final strings = await const CodegenLoader().load('', locale);
    Localization.load(locale, translations: Translations(strings!));
  });

  setUp(() => controller = _FakeProfileController());

  Finder text(String value) => find.text(value, findRichText: true);

  Finder card(String title) =>
      find.ancestor(of: text(title), matching: find.byType(CcSettingsGroup));

  Future<void> pump(
    WidgetTester tester, {
    Map<String, Object> saved = const {},
    int columns = 1,
  }) async {
    SharedPreferences.setMockInitialValues(saved);
    final groups = ProfileGroupsController(ProfileGroupPreferenceDataSource())
      ..onInit();
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: ProfileSettingsSections(
              controller: controller,
              groups: groups,
              columns: columns,
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  void tall(WidgetTester tester) {
    tester.view.physicalSize = const Size(400, 2000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
  }

  testWidgets('three groups in order, all open, then "view more"', (
    tester,
  ) async {
    tall(tester);
    await pump(tester);

    // The groups, and the card of the single row.
    expect(find.byType(CcSettingsGroup), findsNWidgets(4));
    var above = 0.0;
    for (final MapEntry(key: title, value: labels) in rows.entries) {
      final top = tester.getTopLeft(text(title)).dy;
      expect(top, greaterThan(above), reason: title);
      above = top;
      for (final label in labels) {
        expect(
          find.descendant(of: card(title), matching: text(label)),
          findsOneWidget,
          reason: '$title > $label',
        );
      }
    }
    expect(tester.getTopLeft(text('Xem thêm')).dy, greaterThan(above));
  });

  testWidgets('collapsing a card hides its rows and is saved', (tester) async {
    tall(tester);
    await pump(tester);

    await tester.tap(text('Thiết lập cá nhân'));
    await tester.pumpAndSettle();

    expect(text('Năm sinh'), findsNothing);
    expect(text('Đơn vị tiền tệ'), findsOneWidget);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getStringList(savedKey), ['personal']);

    await tester.tap(text('Thiết lập cá nhân'));
    await tester.pumpAndSettle();

    expect(text('Năm sinh'), findsOneWidget);
    expect(prefs.getStringList(savedKey), isEmpty);
  });

  testWidgets('the saved cards start collapsed; unknown names are ignored', (
    tester,
  ) async {
    tall(tester);
    await pump(
      tester,
      saved: {
        // "help" was a group before it became a single row.
        savedKey: [ProfileSettingsGroup.preferences.name, 'help'],
      },
    );

    expect(text('Tùy chỉnh ứng dụng'), findsOneWidget);
    expect(text('Đơn vị tiền tệ'), findsNothing);
    expect(text('Xem thêm'), findsOneWidget);
    expect(text('Năm sinh'), findsOneWidget);
  });

  testWidgets('a collapsed card shows the guideline dot on its header', (
    tester,
  ) async {
    tall(tester);
    await pump(tester);
    controller.guideline.active.value = 'birth_year';
    await tester.pump();

    // Open: the dot is on the row only.
    expect(find.byType(PrjGuidelineBadge), findsOneWidget);

    await tester.tap(text('Thiết lập cá nhân'));
    await tester.pumpAndSettle();

    final badge = tester.widget<PrjGuidelineBadge>(
      find.byType(PrjGuidelineBadge),
    );
    expect(badge.forceHideLabel, isTrue);

    controller.guideline.active.value = null;
    await tester.pump();
    expect(find.byType(PrjGuidelineBadge), findsNothing);
  });

  testWidgets('"view more" lists the help entries and returns the tapped one', (
    tester,
  ) async {
    tall(tester);
    await pump(tester);

    await tester.tap(text('Xem thêm'));
    await tester.pumpAndSettle();

    for (final label in [
      'Xem hướng dẫn lại',
      'Điều khoản sử dụng',
      'Chính sách quyền riêng tư',
      'Đánh giá ứng dụng',
    ]) {
      expect(text(label), findsOneWidget, reason: label);
    }

    await tester.tap(text('Điều khoản sử dụng'));
    await tester.pumpAndSettle();

    expect(find.byType(ProfileHelpSheet), findsNothing);
    expect(controller.openedTerms, 1);
  });

  // The app reads the Dart maps, not the JSON files.
  test('the card titles match the translation files', () async {
    for (final code in ['en', 'vi', 'ja', 'ko', 'zh']) {
      final file = File('../message/assets/translations/$code.json');
      final json = jsonDecode(file.readAsStringSync()) as Map;
      final map = await const CodegenLoader().load('', Locale(code));
      for (final group in ProfileSettingsGroup.values) {
        final key = 'group_${group.name}';
        final expected = (json['profile'] as Map)[key];
        expect(expected, isNotNull, reason: '$code $key');
        expect((map!['profile'] as Map)[key], expected, reason: '$code $key');
      }
    }
  });

  testWidgets('the guideline hint sits under its row, not over its value', (
    tester,
  ) async {
    tall(tester);
    await pump(tester);
    controller.guideline.active.value = 'birth_year';
    await tester.pump();

    final hint = tester.getRect(find.byType(GuidelineHintBubble));
    final value = tester.getRect(text('Chưa đặt'));
    expect(hint.top, greaterThanOrEqualTo(value.bottom));

    // Closing the hint keeps the dot on the row.
    await tester.tap(
      find.descendant(
        of: find.byType(GuidelineHintBubble),
        matching: find.byIcon(Icons.close_outlined),
      ),
    );
    await tester.pump();
    expect(find.byType(GuidelineHintBubble), findsNothing);
    expect(find.byType(PrjGuidelineBadge), findsOneWidget);
  });

  group('every window', () {
    for (final window in [
      ...CcReferenceWindows.portrait,
      ...CcReferenceWindows.landscape,
    ]) {
      testWidgets(window.toString(), (tester) async {
        setTestDevice(tester, window);
        await pump(tester, columns: window.size.width >= 1000 ? 2 : 1);

        expect(tester.takeException(), isNull);
      });
    }
  });
}
