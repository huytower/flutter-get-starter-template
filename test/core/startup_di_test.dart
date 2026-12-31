import 'package:app_config/data/datasources/local/box/app_storage/prj_app_storage.dart';
import 'package:bridge/export_bridge.dart';
import 'package:cc_sdk/export_cc_sdk.dart' hide getIt;
import 'package:domain_features/core/data/sync/account_cleanup_diagnostics.dart';
import 'package:domain_features/core/data/sync/firestore_cache_lifecycle.dart';
import 'package:domain_features/features/firestore/financial_data_sync_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:mobile_flutter_template/core/di/di.config.dart';
import 'package:mobile_flutter_template/core/navigation/auto_route_strategy.dart';
import 'package:mobile_flutter_template/core/navigation/routing_strategy.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test(
    'generated app DI resolves startup routing with its real cleanup binding',
    () async {
      SharedPreferences.setMockInitialValues({});
      PrjAppStorage.instance = PrjAppStorage();
      final locator = GetIt.asNewInstance();
      RoutingStrategy? routing;
      try {
        await locator.init();
        expect(locator.isRegistered<AccountCleanupProvider>(), isTrue);

        await locator.unregister<CcCrashReporter>();
        locator.registerSingleton<CcCrashReporter>(const CcNoopCrashReporter());
        expect(locator<AccountCleanupDiagnostics>(), isNotNull);
        expect(
          locator<FirestoreCacheLifecycle>().diagnostics,
          same(locator<AccountCleanupDiagnostics>()),
        );

        // Replace platform boundaries only; keep the generated provider and
        // routing registrations that failed during real application startup.
        await locator.unregister<CcAnalytics>();
        locator.registerSingleton<CcAnalytics>(const CcNoopAnalytics());
        await locator.unregister<FinancialDataSyncService>();
        locator.registerSingleton<FinancialDataSyncService>(_UnusedSync());

        routing = locator<RoutingStrategy>();
        expect(routing, isA<AutoRouteStrategy>());
        expect(locator<RoutingStrategy>(), same(routing));
        expect(locator<AccountCleanupProvider>(), isNotNull);
      } finally {
        routing?.dispose();
        await locator.reset();
      }
    },
  );
}

class _UnusedSync implements FinancialDataSyncService {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
