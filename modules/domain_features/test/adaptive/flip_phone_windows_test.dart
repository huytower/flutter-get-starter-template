// Main screens on a flip phone's cover (side cutout), turned, and unfolded:
// nothing overflows and nothing runs under the cutout.
import 'dart:io';

import 'package:cc_sdk_ui/export_cc_sdk_ui.dart';
import 'package:domain_features/core/contracts/guideline_provider.dart';
import 'package:domain_features/features/budget_allocation/presentation/widgets/budget_allocation_header.dart';
import 'package:domain_features/features/profile/data/datasources/local/profile_group_preference_datasource.dart';
import 'package:domain_features/features/profile/domain/entities/profile_settings_entity.dart';
import 'package:domain_features/features/profile/presentation/get_x/profile_controller.dart';
import 'package:domain_features/features/profile/presentation/get_x/profile_groups_controller.dart';
import 'package:domain_features/features/profile/presentation/widgets/profile_settings_sections.dart';
import 'package:domain_features/features/report/domain/entities/financial_runway_entity.dart';
import 'package:domain_features/features/report/presentation/get_x/report_controller.dart';
import 'package:domain_features/features/report/presentation/widgets/report_page_header.dart';
// ignore: implementation_imports
import 'package:easy_localization/src/localization.dart';
// ignore: implementation_imports
import 'package:easy_localization/src/translations.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart' hide Translations;
import 'package:message/export_message.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:theme/export_theme.dart';

import 'adaptive_test_devices.dart';

/// Reads assets from the app shell folder.
class _DiskBundle extends CachingAssetBundle {
  @override
  Future<ByteData> load(String key) async {
    final file = File('../../$key');
    if (!file.existsSync()) return rootBundle.load(key);
    return ByteData.view(file.readAsBytesSync().buffer);
  }
}

class _Guideline extends Fake implements GuidelineProvider {
  final RxBool hidden = false.obs;
  final RxnString active = RxnString('birth_year');
  @override
  bool hasTaskActive(String taskId) => active.value == taskId;
  @override
  String get bannerDescription => el('profile.birth_year_task_desc');
  @override
  bool get hasDescriptionHidden => hidden.value;
  @override
  set hasDescriptionHidden(bool value) => hidden.value = value;
  @override
  Color get currentColor => const Color(0xFF7C3AED);
  @override
  bool get hasAvailable => true;
  @override
  int get bounceTrigger => 0;
}

String el(String key) => Localization.instance.tr(key);

class _Profile extends Fake implements ProfileController {
  @override
  final _Guideline guideline = _Guideline();
  @override
  final Rx<ProfileSettingsEntity> settings = const ProfileSettingsEntity().obs;
  @override
  final RxBool aiSharingEnabled = false.obs;
  @override
  String get weeklyAuditDayName =>
      settings.value.weeklyAuditDayIndex < 0 ? '' : 'Sun';
  @override
  String currentLanguageName(BuildContext context) => 'English';
  @override
  final ThemeProvider theme = ThemeProvider(
    _SystemThemeModeStore(),
    _StandardStyleStore(),
  );
}

class _StandardStyleStore extends Fake implements AppStyleStore {
  @override
  AppStyle read() => AppStyle.standard;
}

class _SystemThemeModeStore implements ThemeModeStore {
  @override
  ThemeMode read() => ThemeMode.system;
  @override
  Future<void> write(ThemeMode mode) async {}
}

class _Report extends Fake implements ReportController {
  @override
  final Rx<ReportFilterType> filterType = ReportFilterType.all.obs;
  @override
  final RxnString filterWalletName = RxnString();
  @override
  final RxBool hasEditMode = false.obs;
  @override
  final Rx<FinancialRunwayEntity?> runway = Rx<FinancialRunwayEntity?>(
    const FinancialRunwayEntity(
      months: 0,
      days: 0,
      message: '',
      totalBalance: 0,
      averageMonthlyExpense: 0,
      status: FinancialRunwayStatus.insufficient,
    ),
  );
}

void main() {
  final windows = {
    'cover': CcReferenceWindows.flipCover,
    'cover_land': CcReferenceWindows.flipCover.landscape,
    'inner': CcReferenceWindows.foldInner,
  };

  setUpAll(() async {
    final strings = await const CodegenLoader().load('', const Locale('en'));
    Localization.load(const Locale('en'), translations: Translations(strings!));
  });

  Future<void> shoot(
    WidgetTester tester,
    String name,
    CcReferenceWindow window,
    Widget Function(BuildContext) home,
  ) async {
    setTestDevice(tester, window);
    await tester.pumpWidget(
      MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: createLightTheme(),
        builder: (context, child) =>
            DefaultAssetBundle(bundle: _DiskBundle(), child: child!),
        home: Builder(builder: home),
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull, reason: name);
  }

  for (final MapEntry(key: w, value: window) in windows.entries) {
    testWidgets('budget $w', (tester) async {
      await shoot(
        tester,
        'budget_$w',
        window,
        (context) => Scaffold(
          appBar: buildBudgetAllocationHeader(context, onReconcile: () {}),
          body: SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Container(
                height: 120,
                decoration: BoxDecoration(
                  color: context.ccColorScheme.primary,
                  borderRadius: BorderRadius.circular(20),
                ),
              ),
            ),
          ),
        ),
      );
    });

    testWidgets('report $w', (tester) async {
      await shoot(tester, 'report_$w', window, (context) {
        final header = context.respHeaderHeight(0.26);
        final tabTop = context.respHeaderHeight(0.29) - context.respDim(90) / 2;
        final reserve =
            (header - tabTop).clamp(0, header).toDouble() +
            context.respPadding(CcPaddingParams.SPACE_XS);
        return Scaffold(
          body: Stack(
            children: [
              SizedBox(
                height: header,
                child: ReportPageHeader(
                  controller: _Report(),
                  title: 'Report',
                  onBackPressed: () {},
                  bottomReserve: reserve,
                ),
              ),
              // Stands in for the tab bar, where the page puts it.
              Positioned(
                top: tabTop,
                left: 16,
                right: 16 + MediaQuery.paddingOf(context).right,
                child: Container(
                  height: context.respDim(48),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(24),
                    boxShadow: const [
                      BoxShadow(blurRadius: 8, color: Colors.black26),
                    ],
                  ),
                  child: const Text('Weekly     3 Months     Yearly'),
                ),
              ),
            ],
          ),
        );
      });
    });

    testWidgets('profile $w', (tester) async {
      SharedPreferences.setMockInitialValues({});
      final groups = ProfileGroupsController(ProfileGroupPreferenceDataSource())
        ..onInit();
      await shoot(
        tester,
        'profile_$w',
        window,
        (context) => Scaffold(
          body: CcSideSafeArea(
            child: SingleChildScrollView(
              padding: EdgeInsets.fromLTRB(
                12,
                MediaQuery.paddingOf(context).top + 12,
                12,
                12,
              ),
              child: ProfileSettingsSections(
                controller: _Profile(),
                groups: groups,
              ),
            ),
          ),
        ),
      );
    });

    testWidgets('sheet $w', (tester) async {
      await shoot(
        tester,
        'sheet_$w',
        window,
        (context) => Scaffold(
          body: Center(
            child: TextButton(
              onPressed: () => CcConfirmSheet.show(
                context,
                icon: Icons.delete_outline_rounded,
                title: 'Delete wallet?',
                message: 'Its history is kept.',
                confirmLabel: 'Delete',
              ),
              child: const Text('open'),
            ),
          ),
        ),
      );
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });
  }
}
