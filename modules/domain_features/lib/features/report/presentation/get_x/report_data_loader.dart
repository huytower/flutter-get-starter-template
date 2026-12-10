import 'package:domain_features/core/domain/entities/transaction_entity.dart';
import 'package:injectable/injectable.dart';
import 'package:multiple_result/multiple_result.dart';

import '../../../../core/constant/currency_constants.dart';
import '../../../../core/exchange_rates/currency_conversion_service.dart';
import '../../../../core/exchange_rates/display_currency_converter.dart';
import '../../domain/entities/category_spending_entity.dart';
import '../../domain/entities/financial_runway_entity.dart';
import '../../domain/entities/trend_data_entity.dart';
import '../../domain/report_range.dart';
import '../../domain/usecases/get_category_spending_usecase.dart';
import '../../domain/usecases/get_financial_runway_usecase.dart';
import '../../domain/usecases/get_investment_trend_usecase.dart';
import '../../domain/usecases/get_liability_trend_usecase.dart';
import '../../domain/usecases/get_trend_data_usecase.dart';

/// Everything the report page shows for one range, wallet filter and period.
/// The trends are already in the display currency.
class ReportData {
  const ReportData({
    required this.spendingResult,
    required this.trend,
    required this.runway,
    required this.investmentTrend,
    required this.liabilityTrend,
  });

  final Result<List<CategorySpendingEntity>, dynamic> spendingResult;
  final TrendDataEntity? trend;
  final FinancialRunwayEntity? runway;
  final TrendDataEntity? investmentTrend;
  final TrendDataEntity? liabilityTrend;
}

/// Loads the report page's data in parallel and converts the trends to the
/// display currency.
@injectable
class ReportDataLoader {
  ReportDataLoader(
    this._getCategorySpending,
    this._getFinancialRunway,
    this._getTrendData,
    this._getInvestmentTrend,
    this._getLiabilityTrend,
    this._conversionService,
  );

  final GetCategorySpendingUseCase _getCategorySpending;
  final GetFinancialRunwayUseCase _getFinancialRunway;
  final GetTrendDataUseCase _getTrendData;
  final GetInvestmentTrendUseCase _getInvestmentTrend;
  final GetLiabilityTrendUseCase _getLiabilityTrend;
  final CurrencyConversionService _conversionService;

  Future<ReportData> load({
    required ReportRange range,
    required int offset,
    required String? walletId,
  }) async {
    final bounds = range.bounds();
    final results = await Future.wait([
      _getCategorySpending.call(
        start: bounds.start,
        end: bounds.end,
        walletId: walletId,
        targetCurrency: CurrencyConstants.currentPrimaryCurrency,
      ),
      _getTrendData.call(range: range, offset: offset, walletId: walletId),
      _getFinancialRunway.call(),
      _getInvestmentTrend.call(
        range: range,
        offset: offset,
        walletId: walletId,
      ),
      _getLiabilityTrend.call(range: range, offset: offset, walletId: walletId),
    ]);

    final targetCurrency = CurrencyConstants.currentPrimaryCurrency;
    final trend = results[1] as Result<TrendDataEntity, dynamic>;
    final runway = results[2] as Result<FinancialRunwayEntity, dynamic>;
    final investment = results[3] as Result<TrendDataEntity, dynamic>;
    final liability = results[4] as Result<TrendDataEntity, dynamic>;
    return ReportData(
      spendingResult:
          results[0] as Result<List<CategorySpendingEntity>, dynamic>,
      trend: await _convertTrend(trend.tryGetSuccess(), targetCurrency, range),
      runway: runway.tryGetSuccess(),
      investmentTrend: await _convertTrend(
        investment.tryGetSuccess(),
        targetCurrency,
        range,
      ),
      liabilityTrend: await _convertTrend(
        liability.tryGetSuccess(),
        targetCurrency,
        range,
      ),
    );
  }

  Future<TrendDataEntity?> _convertTrend(
    TrendDataEntity? data,
    String targetCurrency,
    ReportRange range,
  ) async {
    if (data == null) return null;
    final transactions = await DisplayCurrencyConverter(
      _conversionService,
    ).convertTransactions(data.transactions, targetCurrency);
    final conversion = <TrendPoint>[];
    for (final point in data.points) {
      final pointTransactions = transactions.where((transaction) {
        final pointStart = point.date;
        final pointEnd = range == ReportRange.weekly
            ? pointStart.add(
                const Duration(days: 6, hours: 23, minutes: 59, seconds: 59),
              )
            : DateTime(pointStart.year, pointStart.month + 1, 0, 23, 59, 59);
        return !transaction.date.isBefore(pointStart) &&
            !transaction.date.isAfter(pointEnd);
      });
      var income = 0.0;
      var expense = 0.0;
      for (final transaction in pointTransactions) {
        if (transaction.type == TransactionType.income ||
            transaction.type == TransactionType.investmentReturn ||
            transaction.type == TransactionType.debtBorrow ||
            transaction.type == TransactionType.debtCollect) {
          income += transaction.amount;
        } else {
          expense += transaction.amount;
        }
      }
      conversion.add(
        TrendPoint(
          label: point.label,
          income: income,
          expense: expense,
          date: point.date,
        ),
      );
    }
    return TrendDataEntity(
      points: conversion,
      totalIncome: conversion.fold(0, (sum, point) => sum + point.income),
      totalExpense: conversion.fold(0, (sum, point) => sum + point.expense),
      transactions: transactions,
    );
  }
}
