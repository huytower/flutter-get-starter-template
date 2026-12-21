import 'package:bridge/core/di/di.module.dart';
import 'package:bridge/export_bridge.dart';
import 'package:domain_features/features/firestore/financial_data_sync_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:injectable/injectable.dart' show GetItHelper;

void main() {
  test(
    'generated bridge module registers the startup cleanup provider lazily',
    () async {
      final locator = GetIt.asNewInstance();
      var hasCreatedSync = false;
      // This test exercises the composition root, not a service's dependencies.
      locator.registerLazySingleton<FinancialDataSyncService>(() {
        hasCreatedSync = true;
        return _UnusedSync();
      });
      try {
        await BridgePackageModule().init(GetItHelper(locator));
        expect(locator.isRegistered<AccountCleanupProvider>(), isTrue);
        expect(hasCreatedSync, isFalse);
        final provider = locator<AccountCleanupProvider>();
        expect(hasCreatedSync, isTrue);
        expect(locator<AccountCleanupProvider>(), same(provider));
      } finally {
        await locator.reset();
      }
    },
  );
}

class _UnusedSync implements FinancialDataSyncService {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
