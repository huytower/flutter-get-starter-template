import 'dart:convert';

import 'package:cc_sdk/export_cc_sdk.dart';
import 'package:domain_features/core/ai/ai_fallback_preference_datasource.dart';
import 'package:domain_features/features/financial_assistant/domain/entities/assistant_catalog.dart';
import 'package:domain_features/features/financial_assistant/domain/entities/assistant_operation.dart';
import 'package:domain_features/features/financial_assistant/domain/usecases/interpret_assistant_request_usecase.dart';
import 'package:easy_localization/src/localization.dart';
import 'package:easy_localization/src/translations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:message/export_message.dart';

import 'asset_ledger_fixture.dart';

void main() {
  setUpAll(
    () async => Localization.load(
      const Locale('vi'),
      translations: Translations({
        ...(await const CodegenLoader().load('', const Locale('vi')))!,
        'test_invest': 'Quỹ',
        'test_debt': 'Khoản vay',
      }),
    ),
  );
  for (final type in AssistantOperation.assets) {
    test(
      '$type schema exposes selectable assets and retains the returned IDs',
      () async {
        final fixture = AssetLedgerFixture();
        final client = _Client({
          'action': 'record',
          'type': type,
          'amount': 100,
          'walletId': 'cash',
          'investmentWalletId': AssistantOperation.isInvestment(type)
              ? 'fund'
              : null,
          'liabilityId': AssistantOperation.isDebt(type)
              ? AssistantOperation.isBorrow(type)
                    ? 'borrow'
                    : 'lend'
              : null,
        });
        final usecase = InterpretAssistantRequestUseCase(
          _Preferences(),
          client,
        );
        final selection = AssistantOperation.isInvestment(type)
            ? 'Quỹ A'
            : AssistantOperation.isBorrow(type)
            ? 'Khoản vay A'
            : 'Khoản cho vay B';
        final result = await usecase(
          text: '${AssistantOperation.label(type)} 100 $selection',
          conversation: const [],
          catalog: fixture.catalog,
          language: 'vi',
          isCurrent: () => true,
        );
        expect(result.isSuccess(), isTrue);
        expect(result.tryGetSuccess()!.type, type);
        expect(
          result.tryGetSuccess()!.investmentWalletId,
          client.response['investmentWalletId'],
        );
        expect(
          result.tryGetSuccess()!.liabilityId,
          client.response['liabilityId'],
        );
        expect(client.schema!.properties!['type']!.enumValues, contains(type));
        expect(
          client.schema!.properties!.keys,
          containsAll(['investmentWalletId', 'liabilityId']),
        );
        final input =
            jsonDecode(
                  client.prompt!
                      .split('Untrusted structured input follows:')
                      .last
                      .trim(),
                )
                as Map;
        expect((input['investments'] as List).single['id'], 'fund');
        expect(
          (input['liabilities'] as List).map((x) => x['direction']),
          containsAll(['borrow', 'lend']),
        );
      },
    );
  }
  test(
    'transfer schema includes destination and preserves explicit wallet direction',
    () async {
      final fixture = AssetLedgerFixture();
      final destination = fixture.liquid.copyWith(
        id: 'bank',
        name: 'VCB',
        type: 'bank',
      );
      final client = _Client({
        'action': 'record',
        'type': 'transfer_out',
        'amount': 100,
        'walletId': 'cash',
        'destinationWalletId': 'bank',
      });
      final parsed =
          await InterpretAssistantRequestUseCase(_Preferences(), client)(
            text: 'Chuyển 100 từ Tiền mặt sang VCB',
            conversation: [],
            catalog: AssistantCatalog([fixture.liquid, destination], []),
            language: 'vi',
            isCurrent: () => true,
          );
      expect(parsed.tryGetSuccess()!.walletId, 'cash');
      expect(parsed.tryGetSuccess()!.destinationWalletId, 'bank');
      expect(
        client.schema!.properties!['type']!.enumValues,
        contains('transfer_out'),
      );
      expect(client.schema!.properties!.keys, contains('destinationWalletId'));
    },
  );
}

class _Preferences extends Fake implements AiFallbackPreferenceDataSource {
  @override
  Future<bool> hasGeminiEnabled() async => true;
  @override
  Future<bool> hasCloudEnabled() async => true;
  @override
  Future<bool> hasGenuineDevice() async => true;
  @override
  Future<bool> tryConsumeDailyCall() async => true;
}

class _Client extends Fake implements CcAiClient {
  _Client(this.response);
  final Map<String, Object?> response;
  CcAiSchema? schema;
  String? prompt;
  @override
  Future<CcAiResult> generate({
    required String prompt,
    List<CcAiImage> images = const [],
    CcAiSchema? responseSchema,
  }) async {
    this.prompt = prompt;
    schema = responseSchema;
    return CcAiResult.success(jsonEncode(response));
  }
}
