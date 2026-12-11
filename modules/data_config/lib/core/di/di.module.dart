// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint
// coverage:ignore-file

// ignore_for_file: no_leading_underscores_for_library_prefixes

import 'dart:async' as _i687;

import 'package:data_config/core/di/di.dart' as _i177;
import 'package:data_config/core/di/module/data_module.dart' as _i291;
import 'package:data_config/data/ai/ai_quick_entry_config_repository_impl.dart'
    as _i168;
import 'package:data_config/data/exchange_rates/exchange_rate_local_datasource.dart'
    as _i25;
import 'package:data_config/data/exchange_rates/exchange_rate_repository_impl.dart'
    as _i626;
import 'package:data_config/data/exchange_rates/frankfurter_remote.dart'
    as _i1048;
import 'package:data_config/data/exchange_rates/rate_freshness.dart' as _i221;
import 'package:dio/dio.dart' as _i361;
import 'package:domain_features/core/ai/ai_quick_entry_config_repository.dart'
    as _i563;
import 'package:domain_features/core/exchange_rates/exchange_rate_repository.dart'
    as _i104;
import 'package:firebase_auth/firebase_auth.dart' as _i59;
import 'package:firebase_remote_config/firebase_remote_config.dart' as _i627;
import 'package:google_sign_in/google_sign_in.dart' as _i116;
import 'package:injectable/injectable.dart' as _i526;
import 'package:internet_connection_checker_plus/internet_connection_checker_plus.dart'
    as _i161;

class DataConfigPackageModule extends _i526.MicroPackageModule {
// initializes the registration of main-scope dependencies inside of GetIt
  @override
  _i687.FutureOr<void> init(_i526.GetItHelper gh) {
    final firebaseModule = _$FirebaseModule();
    final dataModule = _$DataModule();
    gh.lazySingleton<_i59.FirebaseAuth>(() => firebaseModule.firebaseAuth);
    gh.lazySingleton<_i116.GoogleSignIn>(() => firebaseModule.googleSignIn);
    gh.lazySingleton<_i627.FirebaseRemoteConfig>(
        () => firebaseModule.remoteConfig);
    gh.lazySingleton<_i25.ExchangeRateLocalDataSource>(
        () => _i25.ExchangeRateLocalDataSource());
    gh.lazySingleton<_i221.RateFreshness>(
        () => _i221.RateFreshness.defaultPolicy());
    gh.lazySingleton<_i563.AiQuickEntryConfigRepository>(() =>
        _i168.AiQuickEntryConfigRepositoryImpl(
            gh<_i627.FirebaseRemoteConfig>()));
    gh.lazySingleton<_i361.Interceptor>(
      () => dataModule.cacheInterceptor,
      instanceName: 'cacheInterceptor',
    );
    gh.factory<String>(
      () => dataModule.baseUrl,
      instanceName: 'baseUrl',
    );
    gh.lazySingleton<_i361.Interceptor>(
      () => dataModule.talkerDioLogger,
      instanceName: 'talkerDioLogger',
    );
    gh.lazySingleton<_i361.Interceptor>(
      () => dataModule.curlLoggerInterceptor,
      instanceName: 'curlLoggerInterceptor',
    );
    gh.lazySingleton<_i361.Interceptor>(
      () => dataModule.responseInterceptor,
      instanceName: 'responseInterceptor',
    );
    gh.lazySingleton<_i361.Interceptor>(
      () => dataModule.requestInterceptor(gh<_i161.InternetConnection>()),
      instanceName: 'requestInterceptor',
    );
    gh.lazySingleton<_i361.BaseOptions>(
        () => dataModule.baseOptions(gh<String>(instanceName: 'baseUrl')));
    gh.lazySingleton<List<_i361.Interceptor>>(() => dataModule.interceptors(
          gh<_i361.Interceptor>(instanceName: 'requestInterceptor'),
          gh<_i361.Interceptor>(instanceName: 'responseInterceptor'),
          gh<_i361.Interceptor>(instanceName: 'cacheInterceptor'),
        ));
    gh.lazySingleton<_i361.Dio>(
      () => dataModule.dio(
        gh<_i361.BaseOptions>(),
        gh<List<_i361.Interceptor>>(),
      ),
      instanceName: 'baseDio',
    );
    gh.lazySingleton<_i1048.FrankfurterRemote>(
        () => _i1048.FrankfurterRemote(gh<_i361.Dio>(instanceName: 'baseDio')));
    gh.lazySingleton<_i104.ExchangeRateRepository>(
        () => _i626.ExchangeRateRepositoryImpl(
              gh<_i1048.FrankfurterRemote>(),
              gh<_i25.ExchangeRateLocalDataSource>(),
              gh<_i221.RateFreshness>(),
            ));
  }
}

class _$FirebaseModule extends _i177.FirebaseModule {}

class _$DataModule extends _i291.DataModule {}
