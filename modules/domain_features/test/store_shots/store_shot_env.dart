import 'dart:io';

import 'package:app_config/data/datasources/local/box/app_storage/prj_app_storage.dart';
import 'package:cc_bridge/export_cc_bridge.dart' hide getIt;
import 'package:cc_micro_features/features/auth/domain/repositories/auth_repository.dart';
import 'package:cc_micro_features/features/auth/domain/usecases/delete_account_usecase.dart';
import 'package:cc_sdk/export_cc_sdk.dart' hide getIt;
import 'package:dio/dio.dart';
import 'package:domain_features/core/ai/ai_quick_entry_config_repository.dart';
import 'package:domain_features/core/contracts/financial_refresh_provider.dart';
import 'package:domain_features/core/contracts/guideline_provider.dart';
import 'package:domain_features/core/contracts/navigation_bar_visibility_provider.dart';
import 'package:domain_features/core/contracts/user_level_provider.dart';
import 'package:domain_features/core/di/di.dart';
import 'package:domain_features/core/di/di.module.dart';
import 'package:domain_features/core/domain/entities/user_level_status_entity.dart';
import 'package:domain_features/core/exchange_rates/exchange_rate_failure.dart';
import 'package:domain_features/core/exchange_rates/exchange_rate_repository.dart';
import 'package:domain_features/core/exchange_rates/exchange_rate_result.dart';
import 'package:domain_features/core/exchange_rates/exchange_rate_table.dart';
import 'package:domain_features/core/exchange_rates/rate_provenance.dart';
import 'package:domain_features/hive_registrar.g.dart';
// ignore: implementation_imports
import 'package:easy_localization/src/localization.dart';
// ignore: implementation_imports
import 'package:easy_localization/src/translations.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart' show Color, Locale;
import 'package:flutter/services.dart';
import 'package:get/get.dart' hide Translations;
import 'package:hive_ce/hive.dart';
import 'package:injectable/injectable.dart';
import 'package:internet_connection_checker_plus/internet_connection_checker_plus.dart';
import 'package:message/export_message.dart';
import 'package:multiple_result/multiple_result.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:theme/export_theme.dart';

import '../support/fixed_ai_quick_entry_config.dart';

/// Loads the fonts the store shots are drawn with: the app's Pop font
/// (Plus Jakarta Sans, from the `theme` package) and the Material icons.
Future<void> loadStoreShotFonts() async {
  Future<ByteData> bytes(String path) async =>
      ByteData.sublistView(await File(path).readAsBytes());
  await (FontLoader('packages/theme/$popFontFamily')
        ..addFont(bytes('../theme/assets/fonts/PlusJakartaSans-Variable.ttf')))
      .load();
  await (FontLoader(popFontFamily)
        ..addFont(bytes('../theme/assets/fonts/PlusJakartaSans-Variable.ttf')))
      .load();
  // SDK fonts are optional in CI caches; the bundled Pop font stays required.
  final root = Platform.environment['FLUTTER_ROOT'];
  if (root == null) return;
  final material = '$root/bin/cache/artifacts/material_fonts';
  const sdkFonts = [
    'materialicons-regular.otf',
    'roboto-regular.ttf',
    'roboto-bold.ttf',
  ];
  if (!sdkFonts.every((name) => File('$material/$name').existsSync())) return;
  await (FontLoader(
    'MaterialIcons',
  )..addFont(bytes('$material/materialicons-regular.otf'))).load();
  await (FontLoader('Roboto')
        ..addFont(bytes('$material/roboto-regular.ttf'))
        ..addFont(bytes('$material/roboto-bold.ttf')))
      .load();
}

/// English strings, as the app loads them.
Future<void> loadEnglish() async {
  const locale = Locale('en');
  final strings = await const CodegenLoader().load('', locale);
  Localization.load(locale, translations: Translations(strings!));
}

/// The domain package's real DI over an empty Hive store in a temp folder,
/// with the services the app shell and the bridge normally provide replaced by
/// quiet stand-ins (no Firebase, no network, a signed-out guest at level 3).
Future<Directory> startStoreShotApp() async {
  final dir = await Directory.systemTemp.createTemp('store_shots');
  Hive.init(dir.path);
  Hive.registerAdapters();
  SharedPreferences.setMockInitialValues({'ai_gemini_enabled': true});
  final storage = (await PrjAppStorage.register())!
    ..currencyCode = 'USD'
    ..birthYear = 1999;
  await storage.save();
  CcSdkConfig.configure(const CcSdkConfig(enableLogger: false));

  await getIt.reset();
  Get.reset();
  getIt
    ..registerSingleton<FinancialRefreshProvider>(_Refresh())
    ..registerSingleton<GuidelineProvider>(_Guideline())
    ..registerSingleton<UserLevelProvider>(_Level())
    ..registerSingleton<NavigationBarVisibilityProvider>(_NavigationBar())
    ..registerSingleton<SessionContract>(_Guest())
    ..registerSingleton<AuthRepository>(_Unused())
    ..registerSingleton<AuthCoordinator>(_Unused())
    ..registerSingleton<DeleteAccountUseCase>(_Unused())
    ..registerSingleton<CcDeviceInfoService>(_Unused())
    ..registerSingleton<InternetConnection>(_Unused())
    ..registerSingleton<ThemeProvider>(_Unused())
    ..registerSingleton<ExchangeRateRepository>(_Rates())
    ..registerSingleton<AiQuickEntryConfigRepository>(
      const FixedAiQuickEntryConfig(),
    )
    ..registerSingleton<Dio>(Dio())
    ..registerSingleton<CcAnalytics>(const CcNoopAnalytics())
    ..registerSingleton<CcAiClient>(_Unused())
    ..registerSingleton<CcAppAttestation>(const CcNoopAppAttestation())
    ..registerSingleton<CcCrashReporter>(const CcNoopCrashReporter())
    ..registerSingleton<CcFeedbackReporter>(const CcNoopFeedbackReporter())
    ..registerSingleton<CcLocationService>(CcNoopLocationService())
    ..registerSingleton<CcSpeechRecognizer>(const CcNoopSpeechRecognizer());
  await DomainFeaturesPackageModule().init(GetItHelper(getIt));
  return dir;
}

class _Unused
    implements
        AuthRepository,
        AuthCoordinator,
        DeleteAccountUseCase,
        CcDeviceInfoService,
        InternetConnection,
        ThemeProvider,
        CcAiClient {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Refresh implements FinancialRefreshProvider {
  @override
  dynamic noSuchMethod(Invocation invocation) => Future<void>.value();
}

class _Guideline implements GuidelineProvider {
  @override
  dynamic noSuchMethod(Invocation invocation) =>
      switch (invocation.memberName) {
        #hasAvailable => false,
        #hasTaskCompleted => true,
        #bounceTrigger || #remainingGuidelineStep => 0,
        #hasCreatedFirstInvestment || #hasCreatedFirstLiability => true,
        #hasBannerHidden || #hasDescriptionHidden => true,
        #activeTaskIds || #completedTasks => <String>[],
        #currentTaskId => null,
        #currentColor => const Color(0xFF0F9F8F),
        #bannerDescription => '',
        _ => Future<void>.value(),
      };

  @override
  bool hasTaskActive(String taskId) => false;
}

class _Level implements UserLevelProvider {
  @override
  final UserLevelStatusEntity status = const UserLevelStatusEntity(
    level: 3,
    reconciliationStreak: 4,
    hasMinBudgets: true,
    hasPositiveCashFlow: true,
    fixedBudgetCount: 3,
    completedGuidelineCount: 8,
    hasVip: true,
  );

  @override
  Future<void> refresh() async {}
}

class _NavigationBar implements NavigationBarVisibilityProvider {
  @override
  final ValueListenable<bool> hasHeldHidden = ValueNotifier(false);

  @override
  void holdHidden(Object holder) {}

  @override
  void release(Object holder) {}
}

class _Guest implements SessionContract {
  @override
  bool get hasAuthenticated => false;

  @override
  bool get hasAnonymous => true;

  @override
  CcUserEntity? get currentUser => null;

  @override
  Stream<CcUserEntity?> get userStream => const Stream.empty();

  @override
  dynamic noSuchMethod(Invocation invocation) => Future<void>.value();
}

/// Fixed rates per US dollar, so every conversion is stable between runs.
class _Rates implements ExchangeRateRepository {
  static const Map<String, double> _perDollar = {
    'USD': 1,
    'VND': 26167,
    'EUR': 0.86,
    'JPY': 154,
    'KRW': 1350,
    'CNY': 7.1,
  };

  @override
  Future<Result<ExchangeRateResult, ExchangeRateFailure>> getExchangeRates({
    required String baseCurrency,
    required List<String> quoteCurrencies,
    DateTime? date,
  }) async {
    final base = _perDollar[baseCurrency.toUpperCase()] ?? 1;
    return Success(
      ExchangeRateResult(
        table: ExchangeRateTable(
          baseCurrency: baseCurrency,
          rates: {
            for (final quote in quoteCurrencies)
              quote: (_perDollar[quote.toUpperCase()] ?? 1) / base,
          },
          effectiveDate: DateTime(2026, 12, 4),
          fetchedAt: DateTime(2026, 12, 4),
          provider: 'fixed',
        ),
        provenance: RateProvenance.network,
      ),
    );
  }
}

/// The test bundle, falling back to the app shell's own assets (header
/// backgrounds, wallet art), which live outside this package.
class StoreShotAssetBundle extends CachingAssetBundle {
  @override
  Future<ByteData> load(String key) async {
    try {
      return await rootBundle.load(key);
    } catch (_) {
      final file = File('../../$key');
      return ByteData.sublistView(await file.readAsBytes());
    }
  }
}
