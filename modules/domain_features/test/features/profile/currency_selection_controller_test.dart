import 'dart:async';

import 'package:cc_sdk_data/export_cc_sdk_data.dart';
import 'package:domain_features/core/exchange_rates/conversion_use.dart';
import 'package:domain_features/core/exchange_rates/currency_conversion_service.dart';
import 'package:domain_features/features/profile/presentation/get_x/currency_selection_controller.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:multiple_result/multiple_result.dart';

class _Conversion extends Fake implements CurrencyConversionService {
  final requests = <Completer<Result<Map<String, int>, CcFailure>>>[];

  @override
  Future<Result<Map<String, int>, CcFailure>> convertAll({
    required String baseCurrency,
    required List<String> targetCurrencies,
    bool hasBaseVnd = false,
    DateTime? date,
    ConversionUse use = ConversionUse.display,
  }) {
    final request = Completer<Result<Map<String, int>, CcFailure>>();
    requests.add(request);
    return request.future;
  }
}

void main() {
  test('missing rates keep the current currency selected', () async {
    final conversion = _Conversion();
    final controller = CurrencySelectionController(conversion);
    controller.beginSelection('USD');
    controller.setPrimaryCurrency('VND');
    expect(controller.primaryCurrencyCode.value, 'USD');
    conversion.requests.single.complete(const Error(CcCacheFailure('offline')));
    await Future<void>.delayed(Duration.zero);
    expect(controller.canSelectCurrency('VND'), false);
    expect(controller.primaryCurrencyCode.value, 'USD');
  });

  test('a dismissed sheet cannot update the next selection', () async {
    final conversion = _Conversion();
    final controller = CurrencySelectionController(conversion);
    controller.beginSelection('USD');
    controller.endSelection();
    controller.beginSelection('VND');
    conversion.requests.first.complete(const Success({'EUR': 2}));
    await Future<void>.delayed(Duration.zero);
    expect(controller.convertedAmounts, isEmpty);
    conversion.requests.last.complete(const Success({'USD': 1}));
    await Future<void>.delayed(Duration.zero);
    expect(controller.primaryCurrencyCode.value, 'VND');
    expect(controller.convertedAmounts, {'USD': 1});
  });
}
