part of 'report_controller.dart';

extension _ReportLoading on ReportController {
  Future<void> _loadReport({bool showLoading = true}) async {
    final epoch = _accountEpoch;
    if (showLoading) {
      layoutStatus.value = CcLayoutStatus.loading;
    }

    final bounds = range.value.bounds();
    final walletId = filterWalletId.value;

    final results = await Future.wait([
      _overview.spending(
        start: bounds.start,
        end: bounds.end,
        walletId: walletId,
        targetCurrency: CurrencyConstants.currentPrimaryCurrency,
      ),
      _charts.incomeExpense(
        range: range.value,
        offset: navigationOffset.value,
        walletId: walletId,
      ),
      _overview.runway(),
      _charts.investment(
        range: range.value,
        offset: navigationOffset.value,
        walletId: walletId,
      ),
      _charts.liability(
        range: range.value,
        offset: navigationOffset.value,
        walletId: walletId,
      ),
    ]);

    if (epoch != _accountEpoch) return;
    final spendingResult =
        results[0] as Result<List<CategorySpendingEntity>, CcFailure>;
    final trendResult = results[1] as Result<TrendDataEntity, dynamic>;
    final runwayResult = results[2] as Result<FinancialRunwayEntity, dynamic>;
    final investmentTrendResult =
        results[3] as Result<TrendDataEntity, dynamic>;
    final liabilityTrendResult = results[4] as Result<TrendDataEntity, dynamic>;

    if (spendingResult.isError()) {
      errorMessage.value = spendingResult.tryGetError()!.message;
      layoutStatus.value = CcLayoutStatus.error;
      return;
    }

    final targetCurrency = CurrencyConstants.currentPrimaryCurrency;
    final convertedTrend = await _convertTrend(
      trendResult.tryGetSuccess(),
      targetCurrency,
    );
    final until = await _periodLock.lockedUntil();
    final convertedInvestment = await _convertTrend(
      investmentTrendResult.tryGetSuccess(),
      targetCurrency,
    );
    final convertedLiability = await _convertTrend(
      liabilityTrendResult.tryGetSuccess(),
      targetCurrency,
    );

    if (epoch != _accountEpoch) return;
    spending.assignAll(spendingResult.tryGetSuccess()!);
    trendData.value = convertedTrend;
    runway.value = runwayResult.tryGetSuccess();
    reconciledUntil.value = until;
    investmentTrend.value = convertedInvestment;
    liabilityTrend.value = convertedLiability;
    layoutStatus.value = CcLayoutStatus.success;

    _loadCachedAdviceIfAvailable();

    if (_pendingScrollToDaily) {
      _pendingScrollToDaily = false;
      _scrollToDailyDetail();
    }
  }

  Future<TrendDataEntity?> _convertTrend(
    TrendDataEntity? data,
    String targetCurrency,
  ) async {
    if (data == null) return null;
    final transactions = await DisplayCurrencyConverter(
      _conversionService,
    ).convertTransactions(data.transactions, targetCurrency);
    final conversion = <TrendPoint>[];
    for (final point in data.points) {
      final pointTransactions = transactions.where((transaction) {
        final pointStart = point.date;
        final pointEnd = range.value == ReportRange.weekly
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
