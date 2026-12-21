import 'package:domain_features/features/firestore/financial_data_sync_service.dart';
import 'package:flutter/widgets.dart';
import 'package:injectable/injectable.dart';

import '../contracts/account_cleanup_provider.dart';
import '../widgets/account_cleanup_gate.dart';

@LazySingleton(as: AccountCleanupProvider)
class AccountCleanupProviderImpl implements AccountCleanupProvider {
  AccountCleanupProviderImpl(this._sync);
  final FinancialDataSyncService _sync;

  @override
  Widget wrap(Widget child) => AccountCleanupGate(
    progress: _sync.cleanupProgress,
    recover: _sync.recoverAccountCleanup,
    retry: _sync.retryAccountCleanup,
    child: child,
  );
}
