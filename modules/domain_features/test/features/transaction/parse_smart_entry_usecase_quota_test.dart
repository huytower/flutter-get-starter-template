import 'dart:async';
import 'dart:typed_data';

import 'package:cc_sdk/export_cc_sdk.dart';
import 'package:cc_sdk_data/export_cc_sdk_data.dart';
import 'package:domain_features/core/ai/ai_fallback_preference_datasource.dart';
import 'package:domain_features/core/ai/ai_quick_entry_config.dart';
import 'package:domain_features/core/domain/entities/category_entity.dart';
import 'package:domain_features/core/domain/entities/wallet_entity.dart';
import 'package:domain_features/core/exchange_rates/currency_conversion_service.dart';
import 'package:domain_features/core/exchange_rates/exchange_rate_repository.dart';
import 'package:domain_features/features/category/domain/usecases/get_categories_usecase.dart';
import 'package:domain_features/features/transaction/domain/entities/smart_entry_input.dart';
import 'package:domain_features/features/transaction/domain/usecases/parse_smart_entry_usecase.dart';
import 'package:domain_features/features/wallet/domain/repositories/wallet_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:multiple_result/multiple_result.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../support/fixed_ai_quick_entry_config.dart';

class _StubGetCategories implements GetCategoriesUseCase {
  _StubGetCategories(this.categories);

  final List<CategoryEntity> categories;

  @override
  Future<Result<List<CategoryEntity>, CcFailure>> call() async =>
      Success(categories);
}

class _StubWalletRepository implements WalletRepository {
  @override
  Future<Result<List<WalletEntity>, CcFailure>> getWallets() async =>
      const Success([]);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _UnusedRateRepository implements ExchangeRateRepository {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// App Check refusing to hand out a token ('App attestation failed').
class _FailingAttestation extends CcNoopAppAttestation {
  _FailingAttestation();

  int tokenRequests = 0;

  @override
  Future<String> getToken({bool forceRefresh = false}) async {
    tokenRequests++;
    throw StateError('App attestation failed');
  }
}

const _food = CategoryEntity(
  id: 'food',
  nameKey: 'food',
  iconCode: 0,
  groupId: 'g1',
);

const _text = SmartEntryTextInput('cafe 30k');

ParseSmartEntryUseCase _useCase(
  List<CategoryEntity> categories,
  AiFallbackPreferenceDataSource prefs,
) => ParseSmartEntryUseCase(
  _StubGetCategories(categories),
  CurrencyConversionService(_UnusedRateRepository()),
  const _UnusedAiClient(),
  _StubWalletRepository(),
  prefs,
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late AiFallbackPreferenceDataSource prefs;

  setUp(() async {
    // AI data sharing is opt-in (off by default); these tests cover the quota
    // of a user who already agreed.
    SharedPreferences.setMockInitialValues({'ai_gemini_enabled': true});
    prefs = AiFallbackPreferenceDataSource(
      const FixedAiQuickEntryConfig(),
      const CcNoopAppAttestation(),
    )..enforceDailyLimit = true;
  });

  String? failureOf(Result<Object?, CcFailure> result) =>
      result.tryGetError()?.message;

  group('ParseSmartEntryUseCase quota', () {
    test('fails with gemini_disabled and spends nothing when off', () async {
      await prefs.setGeminiEnabled(false);

      final result = await _useCase([_food], prefs).call(input: _text);

      expect(failureOf(result), ParseSmartEntryUseCase.geminiDisabledReason);
      expect(await prefs.getTodayFallbackCount(), 0);
    });

    test('a device that fails attestation never reaches the model', () async {
      final notGenuine = AiFallbackPreferenceDataSource(
        const FixedAiQuickEntryConfig(),
        _FailingAttestation(),
      )..enforceDailyLimit = true;

      // _UnusedAiClient throws if it is called: no prompt, no call.
      final result = await _useCase([_food], notGenuine).call(input: _text);

      expect(failureOf(result), ParseSmartEntryUseCase.deviceNotGenuineReason);
      expect(await notGenuine.getTodayFallbackCount(), 0);
    });

    test(
      'a failed attestation is remembered, a good one asked again',
      () async {
        final attestation = _FailingAttestation();
        final data = AiFallbackPreferenceDataSource(
          const FixedAiQuickEntryConfig(),
          attestation,
        );

        expect(await data.hasGenuineDevice(), isFalse);
        expect(await data.hasGenuineDevice(), isFalse);
        expect(attestation.tokenRequests, 1);

        data.markDeviceVerdict(isGenuine: true);
        expect(await data.hasGenuineDevice(), isTrue);
      },
    );

    test('fails with daily_limit_reached once the cap is used up', () async {
      for (
        var i = 0;
        i < AiFallbackPreferenceDataSource.defaultDailyCallLimit;
        i++
      ) {
        await prefs.incrementTodayFallbackCount();
      }

      final result = await _useCase([_food], prefs).call(input: _text);

      expect(failureOf(result), ParseSmartEntryUseCase.dailyLimitReachedReason);
      expect(
        await prefs.getTodayFallbackCount(),
        AiFallbackPreferenceDataSource.defaultDailyCallLimit,
      );
    });

    test('fails with cloud_disabled and spends nothing when the remote '
        'policy turns the cloud off', () async {
      final remoteOff = AiFallbackPreferenceDataSource(
        const FixedAiQuickEntryConfig(
          AiQuickEntryConfig(hasCloudEnabled: false),
        ),
        const CcNoopAppAttestation(),
      )..enforceDailyLimit = true;

      final result = await _useCase([_food], remoteOff).call(input: _text);

      expect(failureOf(result), ParseSmartEntryUseCase.cloudDisabledReason);
      expect(await remoteOff.getTodayFallbackCount(), 0);
    });

    test('does not spend a call when there are no categories', () async {
      final result = await _useCase(const [], prefs).call(input: _text);

      expect(failureOf(result), 'no_categories');
      expect(await prefs.getTodayFallbackCount(), 0);
    });

    test('does not spend a call when no image was given', () async {
      final result = await _useCase([
        _food,
      ], prefs).call(input: const SmartEntryImagesInput([]));

      expect(failureOf(result), 'no_input');
      expect(await prefs.getTodayFallbackCount(), 0);
    });

    test('spends exactly one call once the request goes out', () async {
      final result = await _useCase([_food], prefs).call(
        input: SmartEntryImagesInput([
          (bytes: Uint8List(1), mimeType: 'image/jpeg'),
        ]),
      );

      expect(
        failureOf(result),
        isNot(ParseSmartEntryUseCase.dailyLimitReachedReason),
      );
      expect(await prefs.getTodayFallbackCount(), 1);
    });

    test('gives up with ai_timeout when the model never answers', () async {
      final useCase = ParseSmartEntryUseCase(
        _StubGetCategories([_food]),
        CurrencyConversionService(_UnusedRateRepository()),
        _SilentAiClient(),
        _StubWalletRepository(),
        prefs,
      )..textTimeout = const Duration(milliseconds: 20);

      final result = await useCase.call(input: _text);

      expect(failureOf(result), ParseSmartEntryUseCase.timeoutReason);
    });
  });
}

/// A model that never answers (a stalled connection).
class _SilentAiClient implements CcAiClient {
  @override
  Future<CcAiResult> generate({
    required String prompt,
    List<CcAiImage> images = const [],
    CcAiSchema? responseSchema,
  }) => Completer<CcAiResult>().future;
}

/// These tests never reach the AI call; if one does, it fails like an
/// unavailable model rather than touching a real backend.
class _UnusedAiClient implements CcAiClient {
  const _UnusedAiClient();

  @override
  Future<CcAiResult> generate({
    required String prompt,
    List<CcAiImage> images = const [],
    CcAiSchema? responseSchema,
  }) async => CcAiResult.failure(
    CcAiFailure(CcAiFailureKind.unknown, cause: StateError('AI not used')),
  );
}
