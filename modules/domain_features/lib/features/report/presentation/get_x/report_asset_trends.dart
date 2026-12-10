import 'package:cc_sdk_data/export_cc_sdk_data.dart';
import 'package:injectable/injectable.dart';
import 'package:multiple_result/multiple_result.dart';

import '../../domain/entities/trend_data_entity.dart';
import '../../domain/report_range.dart';
import '../../domain/usecases/get_investment_trend_usecase.dart';
import '../../domain/usecases/get_liability_trend_usecase.dart';

/// The two balance-sheet trends shown beside the income/expense trend.
@injectable
class ReportAssetTrends {
  ReportAssetTrends(this._getInvestmentTrend, this._getLiabilityTrend);

  final GetInvestmentTrendUseCase _getInvestmentTrend;
  final GetLiabilityTrendUseCase _getLiabilityTrend;

  Future<Result<TrendDataEntity, CcFailure>> investment({
    required ReportRange range,
    required int offset,
    required String? walletId,
  }) => _getInvestmentTrend.call(
    range: range,
    offset: offset,
    walletId: walletId,
  );

  Future<Result<TrendDataEntity, CcFailure>> liability({
    required ReportRange range,
    required int offset,
    required String? walletId,
  }) =>
      _getLiabilityTrend.call(range: range, offset: offset, walletId: walletId);
}
