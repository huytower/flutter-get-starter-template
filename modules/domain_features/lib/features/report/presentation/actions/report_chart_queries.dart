import 'package:cc_sdk_data/export_cc_sdk_data.dart';
import 'package:injectable/injectable.dart';
import 'package:multiple_result/multiple_result.dart';

import '../../../../core/exchange_rates/currency_conversion_service.dart';
import '../../domain/entities/trend_data_entity.dart';
import '../../domain/report_range.dart';
import '../../domain/usecases/get_investment_trend_usecase.dart';
import '../../domain/usecases/get_liability_trend_usecase.dart';
import '../../domain/usecases/get_trend_data_usecase.dart';

@injectable
class ReportChartQueries {
  ReportChartQueries(
    this._incomeExpense,
    this._investment,
    this._liability,
    this.conversionService,
  );
  final GetTrendDataUseCase _incomeExpense;
  final GetInvestmentTrendUseCase _investment;
  final GetLiabilityTrendUseCase _liability;
  final CurrencyConversionService conversionService;

  Future<Result<TrendDataEntity, CcFailure>> incomeExpense({
    required ReportRange range,
    required int offset,
    String? walletId,
  }) => _incomeExpense(range: range, offset: offset, walletId: walletId);
  Future<Result<TrendDataEntity, CcFailure>> investment({
    required ReportRange range,
    required int offset,
    String? walletId,
  }) => _investment(range: range, offset: offset, walletId: walletId);
  Future<Result<TrendDataEntity, CcFailure>> liability({
    required ReportRange range,
    required int offset,
    String? walletId,
  }) => _liability(range: range, offset: offset, walletId: walletId);
}
