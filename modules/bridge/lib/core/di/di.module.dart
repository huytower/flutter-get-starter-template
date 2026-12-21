// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint
// coverage:ignore-file

// ignore_for_file: no_leading_underscores_for_library_prefixes

import 'dart:async' as _i687;

import 'package:bridge/src/contracts/account_cleanup_provider.dart' as _i918;
import 'package:bridge/src/contracts/app_lifecycle_provider.dart' as _i1025;
import 'package:bridge/src/contracts/book_currency_provider.dart' as _i13;
import 'package:bridge/src/contracts/main_shell_provider.dart' as _i883;
import 'package:bridge/src/contracts/main_tab_contract.dart' as _i1015;
import 'package:bridge/src/contracts/regional_settings_contract.dart' as _i91;
import 'package:bridge/src/coordinators/auth_coordinator_impl.dart' as _i103;
import 'package:bridge/src/coordinators/guideline_task_coordinator_impl.dart'
    as _i67;
import 'package:bridge/src/impl/account_cleanup_provider_impl.dart' as _i946;
import 'package:bridge/src/impl/app_lifecycle_provider_impl.dart' as _i243;
import 'package:bridge/src/impl/book_currency_provider_impl.dart' as _i849;
import 'package:bridge/src/impl/category_change_provider_impl.dart' as _i585;
import 'package:bridge/src/impl/financial_refresh_provider_impl.dart' as _i139;
import 'package:bridge/src/impl/guideline_provider_impl.dart' as _i490;
import 'package:bridge/src/impl/main_shell_provider_impl.dart' as _i598;
import 'package:bridge/src/impl/main_tab_contract_impl.dart' as _i949;
import 'package:bridge/src/impl/navigation_bar_visibility_provider_impl.dart'
    as _i150;
import 'package:bridge/src/impl/regional_settings_contract_impl.dart' as _i576;
import 'package:bridge/src/impl/user_level_provider_impl.dart' as _i533;
import 'package:cc_bridge/export_cc_bridge.dart' as _i727;
import 'package:domain_features/core/contracts/category_change_provider.dart'
    as _i423;
import 'package:domain_features/core/contracts/financial_refresh_provider.dart'
    as _i953;
import 'package:domain_features/core/contracts/guideline_provider.dart'
    as _i373;
import 'package:domain_features/core/contracts/navigation_bar_visibility_provider.dart'
    as _i789;
import 'package:domain_features/core/currency/book_currency_aligner.dart'
    as _i62;
import 'package:domain_features/core/navigation/coordinator/guideline_task_coordinator.dart'
    as _i618;
import 'package:domain_features/export_domain_features.dart' as _i857;
import 'package:domain_features/features/firestore/financial_data_sync_service.dart'
    as _i963;
import 'package:domain_features/features/profile/domain/usecases/get_profile_settings_usecase.dart'
    as _i569;
import 'package:domain_features/features/wallet/domain/repositories/wallet_repository.dart'
    as _i572;
import 'package:injectable/injectable.dart' as _i526;

class BridgePackageModule extends _i526.MicroPackageModule {
// initializes the registration of main-scope dependencies inside of GetIt
  @override
  _i687.FutureOr<void> init(_i526.GetItHelper gh) {
    gh.lazySingleton<_i857.GuidelineProvider>(
        () => _i490.GuidelineProviderImpl());
    gh.lazySingleton<_i1015.MainTabContract>(() => _i949.MainTabContractImpl());
    gh.lazySingleton<_i91.RegionalSettingsContract>(
        () => _i576.RegionalSettingsContractImpl());
    gh.lazySingleton<_i918.AccountCleanupProvider>(() =>
        _i946.AccountCleanupProviderImpl(gh<_i963.FinancialDataSyncService>()));
    gh.lazySingleton<_i727.AuthCoordinator>(
        () => _i103.AuthCoordinatorImpl(gh<_i963.FinancialDataSyncService>()));
    gh.lazySingleton<_i423.CategoryChangeProvider>(
        () => _i585.CategoryChangeProviderImpl());
    gh.lazySingleton<_i1025.AppLifecycleProvider>(
        () => _i243.AppLifecycleProviderImpl());
    gh.lazySingleton<_i789.NavigationBarVisibilityProvider>(
        () => _i150.NavigationBarVisibilityProviderImpl());
    gh.lazySingleton<_i857.UserLevelProvider>(
        () => _i533.UserLevelProviderImpl(gh<_i857.UserLevelController>()));
    gh.lazySingleton<_i618.GuidelineTaskCoordinator>(
        () => _i67.GuidelineTaskCoordinatorImpl(
              gh<_i572.WalletRepository>(),
              gh<_i373.GuidelineProvider>(),
              gh<_i1015.MainTabContract>(),
            ));
    gh.lazySingleton<_i857.FinancialRefreshProvider>(() =>
        _i139.FinancialRefreshProviderImpl(
            gh<_i857.AiAdviceCacheDataSource>()));
    gh.lazySingleton<_i883.MainShellProvider>(() => _i598.MainShellProviderImpl(
        gh<_i789.NavigationBarVisibilityProvider>()));
    gh.lazySingleton<_i13.BookCurrencyProvider>(
        () => _i849.BookCurrencyProviderImpl(
              gh<_i62.BookCurrencyAligner>(),
              gh<_i953.FinancialRefreshProvider>(),
              gh<_i569.GetProfileSettingsUseCase>(),
            ));
  }
}
