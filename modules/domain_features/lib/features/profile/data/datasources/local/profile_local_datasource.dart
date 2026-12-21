import 'dart:async';

import 'package:app_config/core/config/app/prj_feature_flags.dart';
import 'package:app_config/data/datasources/local/box/app_storage/prj_app_storage.dart';
import 'package:cc_sdk/export_cc_sdk.dart';
import 'package:domain_features/core/constant/currency_catalog.dart';
import 'package:domain_features/features/profile/domain/entities/profile_settings_entity.dart';
import 'package:flutter/foundation.dart' show visibleForTesting;
import 'package:injectable/injectable.dart';
import 'package:internet_connection_checker_plus/internet_connection_checker_plus.dart';

import '../../../../../core/constant/currency_constants.dart';
import '../../../../../core/exchange_rates/currency_conversion_service.dart';
import '../../../../../core/migration/financial_schema_migration.dart';

part 'profile_currency_refinement.dart';

typedef GpsCurrencyDetector =
    Future<({String currencyCode, String? countryCode})> Function();

@LazySingleton()
class ProfileLocalDataSource {
  ProfileLocalDataSource(
    this._location,
    InternetConnection connection,
    CurrencyConversionService conversion,
  ) : _canUseCurrency = ((from, to) async => (await conversion.convertAmount(
        amount: 1,
        fromCurrency: from,
        toCurrency: to,
      )).isSuccess()),
      _hasInternet = (() => connection.hasInternetAccess),
      _detectFromGps = (() =>
          CurrencyCatalog.detectSuggestedCurrencyFromGpsWithDetails(_location)),
      _gpsTimeout = gpsDetectionTimeout {
    _location.lastPosition.addListener(_onGpsPositionUpdated);
    connection.onStatusChange.listen((status) {
      if (status == InternetStatus.connected) {
        unawaited(_refineCurrencyFromGps());
      }
    });
  }

  @visibleForTesting
  ProfileLocalDataSource.withGpsDetector(
    this._detectFromGps, {
    Duration timeout = gpsDetectionTimeout,
    CcLocationService? location,
    Future<bool> Function()? hasInternetAccess,
    Future<bool> Function(String from, String to)? canUseCurrency,
  }) : _canUseCurrency = canUseCurrency ?? ((from, to) async => true),
       _hasInternet = hasInternetAccess ?? (() async => true),
       _gpsTimeout = timeout,
       _location = location ?? CcNoopLocationService() {
    _location.lastPosition.addListener(_onGpsPositionUpdated);
  }

  static const Duration gpsDetectionTimeout = Duration(seconds: 15);

  final GpsCurrencyDetector _detectFromGps;
  final Future<bool> Function() _hasInternet;
  final Future<bool> Function(String from, String to) _canUseCurrency;

  Future<bool> _hasConnection() async {
    try {
      return await _hasInternet();
    } catch (_) {
      return false;
    }
  }

  final CcLocationService _location;

  final Duration _gpsTimeout;

  Future<ProfileSettingsEntity> getSettings() async {
    final storage = PrjAppStorage.instance;
    final owner = storage.financialDataOwnerId;

    // Run versioned migration to annotate existing financial records with currencyCode (default VND)
    await FinancialSchemaMigration.runMigrationIfNeeded();

    // Stamp the user-level feature anchor once, the first time settings are
    // read after this feature shipped. Pre-existing reconciliation/budget
    // data must not count toward level progress, so anything dated before
    // this anchor is excluded by the level-computation use case.
    if (storage.levelFeatureAnchorAt == null) {
      storage.levelFeatureAnchorAt = DateTime.now();
      await storage.save();
    }

    // Stamp the first-launch anchor once, the first time settings are ever
    // read on this install. Anchors the "2 weeks after install" Cloud-backup
    // reminder (see CheckCloudBackupReminderUseCase).
    if (storage.firstLaunchAt == null) {
      storage.firstLaunchAt = DateTime.now();
      await storage.save();
    }

    if (storage.currencyCode == null) {
      final online = await _hasConnection();
      final fallback = online
          ? CurrencyCatalog.detectSuggestedCurrencyWithDetails()
          : (
              currencyCode: CurrencyConstants.defaultCurrencyCode,
              countryCode: null,
            );
      final candidate = CurrencyConstants.validateCurrencyCode(
        fallback.currencyCode,
      );
      final hasRate =
          candidate == CurrencyConstants.usd ||
          await _canUseCurrency(CurrencyConstants.usd, candidate);
      if (storage.financialDataOwnerId != owner || storage.currencyCode != null)
        return getSettings();
      storage.currencyCode = hasRate ? candidate : CurrencyConstants.usd;
      storage.currencyDetectionCountryCode = fallback.countryCode;
      storage.currencySelectionSource = CurrencySelectionSources.detected;
      await storage.save();
      unawaited(_refineCurrencyFromGps());
    } else {
      // Validate existing currency code and source
      final validatedCurrencyCode = CurrencyConstants.validateCurrencyCode(
        storage.currencyCode,
      );
      final validatedSource = CurrencySelectionSources.validate(
        storage.currencySelectionSource,
      );
      if (storage.currencyCode != validatedCurrencyCode ||
          storage.currencySelectionSource != validatedSource) {
        storage.currencyCode = validatedCurrencyCode;
        storage.currencySelectionSource = validatedSource;
        await storage.save();
      }

      // If currency was auto-detected (not manually selected by user), refine via GPS in background
      if (storage.currencySelectionSource ==
          CurrencySelectionSources.detected) {
        unawaited(_refineCurrencyFromGps());
      }
    }

    return ProfileSettingsEntity(
      reminderEnabled: storage.reminderEnabled ?? false,
      weeklyAuditDayIndex: storage.weeklyAuditDayIndex ?? 6,
      currencyCode:
          storage.currencyCode ?? CurrencyConstants.defaultCurrencyCode,
      currencySelectionSource: storage.currencySelectionSource,
      currencyDetectionCountryCode: storage.currencyDetectionCountryCode,
      birthYear: storage.birthYear,
      weeklyAuditDayChangedAt: storage.weeklyAuditDayChangedAt,
      levelFeatureAnchorAt: storage.levelFeatureAnchorAt,
      hasVipSwitch: storage.hasVip ?? PrjFeatureFlags.hasVipModeEnabled,
      hasPaidVip: storage.hasPaidVip ?? false,
      highestUserLevelReached: storage.highestUserLevelReached ?? 1,
      firstLaunchAt: storage.firstLaunchAt,
      cloudBackupReminderSentAt: storage.cloudBackupReminderSentAt,
      hasViewedEmergencyFundEbook: storage.hasViewedEmergencyFundEbook ?? false,
      hasSeenTutorial: storage.hasSeenTutorial ?? false,
      hasHeaderFlipped: storage.hasProfileHeaderFlipped ?? false,
      hasCustomizedCategories: storage.hasCustomizedCategories ?? false,
      completedGuidelineTaskIds: storage.completedGuidelineTaskIds ?? const [],
    );
  }

  bool _hasRefinedGps = false;
  Future<void>? _refineCurrencyFuture;

  Future<void> _refineCurrencyFromGps() {
    if (_hasRefinedGps) {
      return _refineCurrencyFuture ?? Future.value();
    }
    _hasRefinedGps = true;
    _refineCurrencyFuture = _doRefineCurrencyFromGps();
    return _refineCurrencyFuture!;
  }

  Future<void> saveSettings(ProfileSettingsEntity entity) async {
    final storage = PrjAppStorage.instance;
    storage.reminderEnabled = entity.reminderEnabled;
    storage.weeklyAuditDayIndex = entity.weeklyAuditDayIndex;
    storage.currencyCode = CurrencyConstants.validateCurrencyCode(
      entity.currencyCode,
    );
    storage.currencySelectionSource = CurrencySelectionSources.validate(
      entity.currencySelectionSource,
    );
    storage.currencyDetectionCountryCode = entity.currencyDetectionCountryCode;
    storage.birthYear = entity.birthYear;
    storage.weeklyAuditDayChangedAt = entity.weeklyAuditDayChangedAt;
    storage.levelFeatureAnchorAt = entity.levelFeatureAnchorAt;
    storage.hasVip = entity.hasVipSwitch;
    storage.hasPaidVip = entity.hasPaidVip;
    storage.highestUserLevelReached = entity.highestUserLevelReached;
    storage.firstLaunchAt = entity.firstLaunchAt;
    storage.cloudBackupReminderSentAt = entity.cloudBackupReminderSentAt;
    storage.hasViewedEmergencyFundEbook = entity.hasViewedEmergencyFundEbook;
    storage.hasSeenTutorial = entity.hasSeenTutorial;
    storage.hasProfileHeaderFlipped = entity.hasHeaderFlipped;
    storage.hasCustomizedCategories = entity.hasCustomizedCategories;
    storage.completedGuidelineTaskIds = entity.completedGuidelineTaskIds;
    await storage.save();
  }
}
