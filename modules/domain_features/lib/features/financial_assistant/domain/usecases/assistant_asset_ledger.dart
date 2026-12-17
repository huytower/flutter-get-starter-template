import 'package:cc_sdk_data/export_cc_sdk_data.dart';
import 'package:easy_localization/easy_localization.dart' as el;
import 'package:flutter/material.dart' show DateUtils;
import 'package:injectable/injectable.dart';
import 'package:message/export_message.dart';
import 'package:multiple_result/multiple_result.dart';

import '../../../../core/constant/currency_constants.dart';
import '../../../../core/domain/entities/category_entity.dart';
import '../../../../core/domain/entities/transaction_entity.dart';
import '../../../../core/exchange_rates/currency_conversion_service.dart';
import '../../../liability/domain/usecases/get_liability_balances_usecase.dart';
import '../../../liability/domain/usecases/record_liability_payment_usecase.dart';
import '../../../transaction/domain/entities/investment_direction.dart';
import '../../../transaction/domain/repositories/transaction_repository.dart';
import '../../../transaction/domain/usecases/create_investment_transaction_usecase.dart';
import '../entities/assistant_catalog.dart';
import '../entities/assistant_entry.dart';
import '../entities/assistant_operation.dart';
import '../entities/assistant_request.dart';
import 'assistant_asset_catalog.dart';

/// Uses the same domain commands as the investment, borrow and lend forms.
@injectable
class AssistantAssetLedger {
  const AssistantAssetLedger(
    this._investment,
    this._payment,
    this._transactions,
    this._catalog,
    this._conversion,
  );
  final CreateInvestmentTransactionUseCase _investment;
  final RecordLiabilityPaymentUseCase _payment;
  final TransactionRepository _transactions;
  final AssistantAssetCatalog _catalog;
  final CurrencyConversionService _conversion;

  Future<Result<AssistantEntry, CcFailure>> resolve(
    AssistantRequest request,
    AssistantCatalog catalog,
  ) async {
    if (!AssistantOperation.assets.contains(request.type))
      return const Error(CcValidationFailure(PrjLocaleKeys.assistant_missing));
    if (!_catalog.allows(request.type))
      return Error(
        CcValidationFailure(
          AssistantOperation.isInvestment(request.type)
              ? PrjLocaleKeys.level_lock_investment_desc
              : PrjLocaleKeys.level_lock_liability_desc,
        ),
      );
    final wallet = catalog.wallet(request.walletId);
    final position = catalog.investment(request.investmentWalletId);
    final debt = catalog.liability(request.liabilityId, request.type);
    final amount = request.amount;
    if (wallet == null ||
        amount == null ||
        amount <= 0 ||
        AssistantOperation.isInvestment(request.type) && position == null ||
        AssistantOperation.isDebt(request.type) && debt == null) {
      return const Error(CcValidationFailure(PrjLocaleKeys.assistant_missing));
    }
    final category = position != null
        ? catalog.category(position.categoryId, CategoryType.investment)
        : CategoryEntity(
            id: debt!.liability.categoryId,
            nameKey:
                debt.liability.categoryNameKey ?? debt.liability.categoryLabel,
            iconCode: debt.liability.categoryIconCode ?? 0,
            iconFamily: debt.liability.categoryIconFamily,
            groupId: CategoryType.liability,
            type: CategoryType.liability,
          );
    if (category == null)
      return const Error(CcValidationFailure(PrjLocaleKeys.assistant_missing));
    final currency = CurrencyConstants.currentPrimaryCurrency;
    final book = await _convert(amount, request.currency ?? currency, currency);
    if (book.isError()) return Error(book.tryGetError()!);
    final liquid = await _convert(
      book.tryGetSuccess()!,
      currency,
      wallet.currencyCode,
    );
    if (liquid.isError()) return Error(liquid.tryGetError()!);
    int? positionAmount;
    if (position != null && request.type == TransactionType.investmentOut) {
      final converted = await _convert(
        book.tryGetSuccess()!,
        currency,
        position.currencyCode,
      );
      if (converted.isError()) return Error(converted.tryGetError()!);
      positionAmount = converted.tryGetSuccess();
    }
    return Success(
      AssistantEntry(
        type: request.type,
        investment: position,
        investmentAmount: positionAmount,
        liability: debt,
        wallet: wallet,
        category: category,
        date: request.date ?? DateTime.now(),
        bookAmount: book.tryGetSuccess()!,
        walletAmount: liquid.tryGetSuccess()!,
        hasTime: request.hasTime,
        note: request.note ?? '',
      ),
    );
  }

  Future<Result<TransactionEntity, CcFailure>> record(
    AssistantEntry entry, {
    required String id,
    required bool Function() canWrite,
  }) async {
    if (!_catalog.allows(entry.transactionType))
      return const Error(
        CcValidationFailure(PrjLocaleKeys.assistant_cancelled),
      );
    if (!canWrite())
      return const Error(
        CcValidationFailure(PrjLocaleKeys.assistant_cancelled),
      );
    final existing = await _transactions.getTransactionById(id);
    if (existing.isError()) return Error(existing.tryGetError()!);
    if (existing.tryGetSuccess() case final record?) {
      return await verify(entry, record)
          ? Success(record)
          : const Error(
              CcValidationFailure(PrjLocaleKeys.assistant_verify_pending),
            );
    }
    if (!canWrite())
      return const Error(
        CcValidationFailure(PrjLocaleKeys.assistant_cancelled),
      );
    if (entry.investment case final position?) {
      final result = await _investment(
        CreateInvestmentTransactionParams(
          direction: entry.transactionType == TransactionType.investmentOut
              ? InvestmentDirection.contribute
              : InvestmentDirection.returnProfit,
          transactionId: id,
          canWrite: () => canWrite() && _catalog.allows(entry.transactionType),
          liquidWalletId: entry.wallet.id,
          investmentWalletId: position.id,
          categoryId: entry.category.id,
          categoryLabel: el.tr(entry.category.nameKey),
          categoryIconCode: entry.category.iconCode,
          categoryIconFamily: entry.category.iconFamily,
          amount: entry.bookAmount,
          note: entry.note,
          date: entry.date,
        ),
      );
      if (result.isError()) return Error(result.tryGetError()!);
    } else {
      // Reload the live outstanding amount, including synthetic liability groups.
      final loaded = await _catalog.liabilities();
      if (loaded.isError()) return Error(loaded.tryGetError()!);
      final selected = loaded
          .tryGetSuccess()!
          .where(
            (item) =>
                item.liability.id == entry.liability!.liability.id &&
                item.liability.hasBorrow ==
                    AssistantOperation.isBorrow(entry.transactionType),
          )
          .toList();
      if (selected.length != 1)
        return const Error(
          CcValidationFailure(PrjLocaleKeys.transaction_liability_not_found),
        );
      final live = selected.single;
      final result = await _payment(
        RecordLiabilityPaymentParams(
          liabilityId: live.liability.id,
          listedLiability: live.liability,
          hasSettlement: AssistantOperation.isSettlement(entry.transactionType),
          outstandingBalance: live.outstandingBalance,
          transactionId: id,
          canWrite: () => canWrite() && _catalog.allows(entry.transactionType),
          walletId: entry.wallet.id,
          amount: entry.bookAmount,
          note: entry.note,
          date: entry.date,
        ),
      );
      if (result.isError()) return Error(result.tryGetError()!);
    }
    final found = await _transactions.getTransactionById(id);
    if (found.isError()) return Error(found.tryGetError()!);
    final record = found.tryGetSuccess();
    return record != null && await verify(entry, record)
        ? Success(record)
        : const Error(
            CcValidationFailure(PrjLocaleKeys.assistant_verify_pending),
          );
  }

  Future<bool> verify(AssistantEntry entry, TransactionEntity record) async {
    final dateMatches = DateUtils.isSameDay(entry.date, DateTime.now())
        ? DateUtils.isSameDay(record.date, entry.date)
        : record.date.isAtSameMomentAs(entry.date);
    if (!dateMatches ||
        record.hasDeleted ||
        record.type != entry.transactionType ||
        record.walletId != entry.wallet.id ||
        record.amount != entry.walletAmount ||
        record.currencyCode != entry.wallet.currencyCode ||
        record.categoryId != entry.category.id ||
        record.note != entry.note)
      return false;
    if (entry.investment case final position?) {
      if (record.investmentWalletId != position.id) return false;
      if (entry.transactionType == TransactionType.investmentOut) {
        if (record.transferId != record.id) return false;
        final mirror = (await _transactions.getTransactionById(
          '${record.id}_in',
        )).tryGetSuccess();
        return mirror != null &&
            !mirror.hasDeleted &&
            mirror.type == TransactionType.investmentIn &&
            mirror.transferId == record.id &&
            mirror.walletId == position.id &&
            mirror.investmentWalletId == position.id &&
            mirror.currencyCode == position.currencyCode &&
            mirror.amount == entry.investmentAmount &&
            mirror.categoryId == entry.category.id &&
            mirror.note == entry.note &&
            mirror.date.isAtSameMomentAs(record.date);
      }
    }
    if (entry.liability case final debt?) {
      final expectedId =
          debt.liability.id.startsWith(syntheticLiabilityIdPrefix)
          ? null
          : debt.liability.id;
      if (record.liabilityId != expectedId) return false;
    }
    return true;
  }

  Future<Result<int, CcFailure>> _convert(int amount, String from, String to) =>
      from.toUpperCase() == to.toUpperCase()
      ? Future.value(Success(amount))
      : _conversion.convertAmount(
          amount: amount,
          fromCurrency: from,
          toCurrency: to,
        );
}
