import 'dart:async';

import 'package:cc_sdk_data/export_cc_sdk_data.dart';
import 'package:cc_sdk_ui/export_cc_sdk_ui.dart';
import 'package:domain_features/core/contracts/user_level_provider.dart';
import 'package:domain_features/features/report/domain/entities/category_spending_entity.dart';
import 'package:domain_features/features/report/domain/entities/financial_runway_entity.dart';
import 'package:domain_features/features/report/domain/entities/trend_data_entity.dart';
import 'package:domain_features/features/report/domain/report_range.dart';
import 'package:domain_features/features/report/presentation/actions/report_advice_access.dart';
import 'package:domain_features/features/report/presentation/actions/report_chart_queries.dart';
import 'package:domain_features/features/report/presentation/actions/report_overview_queries.dart';
import 'package:domain_features/features/report/presentation/get_x/report_controller.dart';
import 'package:domain_features/features/transaction/domain/services/reconciled_period_lock.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:multiple_result/multiple_result.dart';

class _Overview extends Fake implements ReportOverviewQueries {
  final response = Completer<Result<List<CategorySpendingEntity>, CcFailure>>();
  @override
  Future<Result<List<CategorySpendingEntity>, CcFailure>> spending({
    required DateTime start,
    required DateTime end,
    String? walletId,
    required String targetCurrency,
  }) => response.future;
  @override
  Future<Result<FinancialRunwayEntity, CcFailure>> runway() async =>
      const Error(CcCacheFailure('old request'));
}

class _Charts extends Fake implements ReportChartQueries {
  @override
  Future<Result<TrendDataEntity, CcFailure>> incomeExpense({
    required ReportRange range,
    required int offset,
    String? walletId,
  }) async => const Error(CcCacheFailure('old request'));
  @override
  Future<Result<TrendDataEntity, CcFailure>> investment({
    required ReportRange range,
    required int offset,
    String? walletId,
  }) async => const Error(CcCacheFailure('old request'));
  @override
  Future<Result<TrendDataEntity, CcFailure>> liability({
    required ReportRange range,
    required int offset,
    String? walletId,
  }) async => const Error(CcCacheFailure('old request'));
}

class _Advice extends Fake implements ReportAdviceAccess {}

class _Level extends Fake implements UserLevelProvider {}

class _Lock extends Fake implements ReconciledPeriodLock {}

void main() {
  test(
    'a delayed report cannot publish an old account failure after reset',
    () async {
      final overview = _Overview();
      final controller = ReportController(
        overview,
        _Charts(),
        _Advice(),
        _Level(),
        _Lock(),
      );
      controller.layoutStatus.value = CcLayoutStatus.success;
      final request = controller.load(showLoading: false);
      controller.clearForAccount();
      overview.response.complete(const Error(CcCacheFailure('account A')));
      await request;
      expect(controller.layoutStatus.value, CcLayoutStatus.success);
      expect(controller.errorMessage.value, isNot('account A'));
      expect(controller.spending, isEmpty);
    },
  );
}
