import 'dart:async';

import 'package:cc_sdk/export_cc_sdk.dart';
import 'package:get/get.dart';
import 'package:injectable/injectable.dart';

import '../../../../core/constant/currency_constants.dart';
import '../../../../core/exchange_rates/currency_conversion_service.dart';
import '../../../../core/get_x/prj_get_controller.dart';

@injectable
class CurrencySelectionController extends PrjGetController {
  CurrencySelectionController(this._conversionService);

  final CurrencyConversionService _conversionService;

  final RxString primaryCurrencyCode = 'USD'.obs;
  final RxBool showHiddenTags = false.obs;
  final RxMap<String, int> convertedAmounts = <String, int>{}.obs;
  final RxMap<String, bool> loadingRateByCurrency = <String, bool>{}.obs;
  bool _initialized = false;
  bool hasDisplayOnly = false;

  bool get hasInitialized => _initialized;

  void beginSelection(String initialCurrencyCode, {bool displayOnly = false}) {
    hasDisplayOnly = displayOnly;
    _initialized = false;
    showHiddenTags.value = false;
    loadInitialCurrency(initialCurrencyCode);
  }

  void endSelection() {
    _activeRequest = null;
    _initialized = false;
    convertedAmounts.clear();
    loadingRateByCurrency.clear();
  }

  void loadInitialCurrency(String initialCurrencyCode) {
    if (_initialized) return;
    _initialized = true;
    primaryCurrencyCode.value = CurrencyConstants.validateCurrencyCode(
      initialCurrencyCode,
    );
    unawaited(loadConvertedRates());
  }

  bool canSelectCurrency(String code) =>
      code == primaryCurrencyCode.value ||
      (loadingRateByCurrency[code] == false &&
          (convertedAmounts[code] ?? 0) > 0);

  void setPrimaryCurrency(String code) {
    if (!canSelectCurrency(code)) return;
    final normalized = CurrencyConstants.validateCurrencyCode(code);
    if (primaryCurrencyCode.value.toUpperCase() == normalized) return;
    primaryCurrencyCode.value = normalized;
    unawaited(loadConvertedRates());
  }

  void toggleHiddenTags() {
    showHiddenTags.value = !showHiddenTags.value;
  }

  Future<void> loadConvertedRates() async {
    final requestCurrency = primaryCurrencyCode.value;
    convertedAmounts.clear();
    loadingRateByCurrency.clear();
    final requestId = Object();
    _activeRequest = requestId;
    final baseCurrency = requestCurrency;

    final bool hasBaseVnd = baseCurrency.toUpperCase() == 'VND';
    final otherCodes = CurrencyConstants.supportedCurrencyCodes
        .where((c) => c.toUpperCase() != baseCurrency.toUpperCase())
        .toList();

    for (final code in otherCodes) {
      loadingRateByCurrency[code] = true;
    }

    final result = await _conversionService.convertAll(
      baseCurrency: baseCurrency,
      targetCurrencies: otherCodes,
      hasBaseVnd: hasBaseVnd,
    );

    if (!identical(_activeRequest, requestId)) return;

    for (final code in otherCodes) {
      loadingRateByCurrency[code] = false;
    }

    result.when(
      (map) {
        convertedAmounts.assignAll(map);
      },
      (error) {
        for (final code in otherCodes) {
          convertedAmounts[code] = 0;
        }
        'Batch rate conversion failed for base $baseCurrency: $error'.Log(
          'CurrencySelectionController',
        );
      },
    );
  }

  Object? _activeRequest;
}
