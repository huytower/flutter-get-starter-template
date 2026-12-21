import 'package:cc_sdk/export_cc_sdk.dart';
import 'package:cc_sdk_data/export_cc_sdk_data.dart';
import 'package:injectable/injectable.dart';
import 'package:multiple_result/multiple_result.dart';

import '../../../../core/ai/ai_advice_cache_datasource.dart';
import '../../../../core/ai/ai_fallback_preference_datasource.dart';
import '../../../../core/exchange_rates/currency_conversion_service.dart';
import '../../domain/entities/ai_advice_entity.dart';
import '../../domain/usecases/generate_ai_financial_advice_usecase.dart';

@injectable
class ReportAdviceAccess {
  ReportAdviceAccess(
    this._generate,
    this.preferences,
    this.cache,
    this._analytics,
  );
  final GenerateAiFinancialAdviceUseCase _generate;
  final AiFallbackPreferenceDataSource preferences;
  final AiAdviceCacheDataSource cache;
  final CcAnalytics _analytics;

  void logEvent({required String name}) => _analytics.logEvent(name: name);
  Future<Result<AiAdviceEntity, CcFailure>> generate({
    required String targetCurrency,
    required CurrencyConversionService conversionService,
    required String languageCode,
  }) => _generate(
    targetCurrency: targetCurrency,
    conversionService: conversionService,
    languageCode: languageCode,
  );
}
