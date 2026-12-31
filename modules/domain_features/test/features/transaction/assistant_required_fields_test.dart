import 'package:domain_features/core/constant/currency_constants.dart';
import 'package:domain_features/core/domain/entities/category_entity.dart';
import 'package:domain_features/core/domain/entities/wallet_entity.dart';
import 'package:domain_features/core/exchange_rates/currency_conversion_service.dart';
import 'package:domain_features/core/exchange_rates/exchange_rate_repository.dart';
import 'package:domain_features/features/financial_assistant/domain/entities/assistant_catalog.dart';
import 'package:domain_features/features/financial_assistant/domain/entities/assistant_explicit_fields.dart';
import 'package:domain_features/features/financial_assistant/domain/entities/assistant_request.dart';
import 'package:domain_features/features/financial_assistant/domain/usecases/assistant_asset_ledger.dart';
import 'package:domain_features/features/financial_assistant/domain/usecases/assistant_ledger.dart';
import 'package:domain_features/features/financial_assistant/domain/usecases/assistant_transfer_ledger.dart';
import 'package:domain_features/features/transaction/domain/repositories/transaction_repository.dart';
import 'package:domain_features/features/transaction/domain/usecases/create_transaction_usecase.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  for (final type in ['expense', 'income']) {
    test('$type allows omitted note and date', () async {
      final now = DateTime.now();
      final catalog = AssistantCatalog(
        [
          WalletEntity(
            id: 'cash',
            name: '',
            balance: 900000,
            iconCode: 0,
            type: WalletType.cash,
            currencyCode: CurrencyConstants.currentPrimaryCurrency,
            createdAt: now,
            updatedAt: now,
          ),
        ],
        [
          CategoryEntity(
            id: 'category',
            nameKey: 'test_category',
            iconCode: 0,
            groupId: 'daily',
            type: type,
          ),
        ],
      );
      final request = AssistantRequest(
        action: 'record',
        type: type,
        amount: 85000,
        walletId: 'cash',
        categoryId: 'category',
      );
      expect(
        const AssistantExplicitFields().missing(request, catalog),
        isEmpty,
      );
      final ledger = AssistantLedger(
        _Repository(),
        _Create(),
        CurrencyConversionService(_Rates()),
        _Assets(),
        _Transfers(),
      );
      final resolved = await ledger.resolve(request, catalog);
      expect(resolved.isSuccess(), isTrue);
      final entry = resolved.tryGetSuccess()!;
      expect(entry.note, '');
      expect(DateUtils.isSameDay(entry.date, now), isTrue);
      final dated = await ledger.resolve(
        request.withDate(DateTime(2026, 1, 2)),
        catalog,
      );
      expect(dated.tryGetSuccess()!.date, DateTime(2026, 1, 2));
      final incomplete = await ledger.resolve(
        AssistantRequest(action: 'record', type: type),
        catalog,
      );
      expect(incomplete.isError(), isTrue);
    });
  }
}

class _Repository extends Fake implements TransactionRepository {}

class _Create extends Fake implements CreateTransactionUseCase {}

class _Rates extends Fake implements ExchangeRateRepository {}

class _Assets extends Fake implements AssistantAssetLedger {}

class _Transfers extends Fake implements AssistantTransferLedger {}
