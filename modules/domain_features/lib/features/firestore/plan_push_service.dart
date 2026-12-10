import 'package:app_config/data/datasources/local/box/prj_hive_box.dart';
import 'package:injectable/injectable.dart';

import '../../features/budget_limit/data/datasources/budget_limit_sync_datasource.dart';
import '../../features/budget_limit/data/models/budget_limit_model.dart';
import '../../features/category/data/datasources/category_sync_datasource.dart';
import '../../features/category/data/models/category_model.dart';
import '../../features/liability/data/datasources/liability_sync_datasource.dart';
import '../../features/liability/data/models/liability_model.dart';
import 'pending_record_pusher.dart';

/// Pushes the records that describe the user's plans: budgets, categories and
/// loans.
@lazySingleton
class PlanPushService {
  PlanPushService(
    this._pusher,
    this._budgetSync,
    this._categorySync,
    this._liabilitySync,
  );

  final PendingRecordPusher _pusher;
  final BudgetLimitSyncDataSource _budgetSync;
  final CategorySyncDataSource _categorySync;
  final LiabilitySyncDatasource _liabilitySync;

  Future<void> pushPending() async {
    await _pusher.pushBox<BudgetLimitModel>(
      boxName: PrjHiveBox.BUDGET_BOX_NAME,
      syncFn: _budgetSync.syncBudget,
    );
    await _pusher.pushBox<CategoryModel>(
      boxName: PrjHiveBox.CATEGORY_BOX_NAME,
      syncFn: _categorySync.syncCategory,
    );
    await _pusher.pushBox<LiabilityModel>(
      boxName: PrjHiveBox.LIABILITY_BOX_NAME,
      syncFn: _liabilitySync.syncLiability,
    );
  }
}
