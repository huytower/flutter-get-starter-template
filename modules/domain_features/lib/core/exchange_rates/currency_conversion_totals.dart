import 'package:cc_sdk_data/export_cc_sdk_data.dart';
import 'package:domain_features/core/constant/currency_catalog.dart';
import 'package:domain_features/core/exchange_rates/conversion_use.dart';
import 'package:domain_features/core/exchange_rates/currency_amount.dart';
import 'package:domain_features/core/exchange_rates/whole_unit_rounding.dart';
import 'package:multiple_result/multiple_result.dart';
import 'currency_conversion_service.dart';

/// Totals over several currencies, built on [CurrencyConversionService]'s
/// batch conversion.
extension CurrencyConversionTotals on CurrencyConversionService {
  Future<Result<int, CcFailure>> convertTotal({
    required Map<String, int> amountsByCurrency,
    required String targetCurrency,
    DateTime? date,
    ConversionUse use = ConversionUse.display,
  }) async {
    if (amountsByCurrency.isEmpty) return const Success(0);

    final targetDef = CurrencyCatalog.tryGetDefinition(targetCurrency);
    if (targetDef == null) {
      return const Error(
        CcValidationFailure('Unsupported target currency code for conversion'),
      );
    }

    final grouped = <String, int>{};
    for (final entry in amountsByCurrency.entries) {
      final definition = CurrencyCatalog.tryGetDefinition(entry.key);
      if (definition == null) {
        return Error(
          CcValidationFailure('Unsupported currency code: ${entry.key}'),
        );
      }
      grouped.update(
        definition.code,
        (value) => value + entry.value,
        ifAbsent: () => entry.value,
      );
    }

    final convertedGroups = await convertBatch(
      amountsByCurrency: grouped,
      targetCurrency: targetDef.code,
      date: date,
      use: use,
    );
    if (convertedGroups.isError()) {
      return Error(convertedGroups.tryGetError()!);
    }

    return Success(
      convertedGroups.tryGetSuccess()!.values.fold<int>(
        0,
        (sum, amount) => sum + amount,
      ),
    );
  }

  Future<Result<List<int>, CcFailure>> convertAmounts({
    required List<CurrencyAmount> amounts,
    required String targetCurrency,
    DateTime? date,
    ConversionUse use = ConversionUse.display,
  }) async {
    if (amounts.isEmpty) return const Success([]);

    final totals = <String, int>{};
    for (final item in amounts) {
      final code = CurrencyCatalog.tryGetDefinition(item.currencyCode)?.code;
      if (code == null) {
        return Error(
          CcValidationFailure(
            'Unsupported currency code: ${item.currencyCode}',
          ),
        );
      }
      totals.update(
        code,
        (value) => value + item.amount,
        ifAbsent: () => item.amount,
      );
    }

    final converted = await convertBatch(
      amountsByCurrency: totals,
      targetCurrency: targetCurrency,
      date: date,
      use: use,
    );
    if (converted.isError()) return Error(converted.tryGetError()!);

    final convertedTotals = converted.tryGetSuccess()!;
    return Success([
      for (final item in amounts)
        _scaleConvertedAmount(
          item.amount,
          totals[item.currencyCode.toUpperCase()]!,
          convertedTotals[item.currencyCode.toUpperCase()]!,
        ),
    ]);
  }

  int _scaleConvertedAmount(int amount, int sourceTotal, int convertedTotal) {
    if (sourceTotal == 0) return 0;
    return WholeUnitRounding.round(amount * convertedTotal / sourceTotal);
  }
}
