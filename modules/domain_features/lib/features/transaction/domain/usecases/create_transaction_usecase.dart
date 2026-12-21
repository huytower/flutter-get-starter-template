import 'dart:async';

import 'package:cc_sdk_data/export_cc_sdk_data.dart';
import 'package:domain_features/core/domain/entities/transaction_entity.dart';
import 'package:domain_features/core/domain/services/entry_date.dart';
import 'package:injectable/injectable.dart';
import 'package:message/prj_locale_keys.dart';
import 'package:multiple_result/multiple_result.dart';

import '../../../../core/constant/currency_constants.dart';
import '../../../../core/exchange_rates/currency_conversion_service.dart';
import '../../../wallet/domain/repositories/wallet_repository.dart';
import '../../../wallet/domain/usecases/get_wallet_book_balance_usecase.dart';
import '../repositories/transaction_repository.dart';

/// Input for [CreateTransactionUseCase].
class CreateTransactionParams {
  /// `'income'` or `'expense'`.
  final String type;
  final int amount;

  /// FK to the selected [CategoryEntity] (expense only).
  final String categoryId;

  /// Denormalized category label stored for display.
  final String categoryLabel;

  final int? categoryIconCode;
  final String? categoryIconFamily;

  final String? budgetId;

  final String walletId;
  final String? note;
  final DateTime date;

  /// Foreground-only GPS fix captured when the entry form opened (Phase 3.5
  /// location-based suggestion). Null when unavailable/denied.
  final double? lat;
  final double? lng;

  const CreateTransactionParams({
    required this.type,
    required this.amount,
    this.categoryId = '',
    this.categoryLabel = '',
    this.categoryIconCode,
    this.categoryIconFamily,
    this.budgetId,
    required this.walletId,
    this.note,
    required this.date,
    this.lat,
    this.lng,
  });
}

/// Records an income/expense transaction — the app's core "nhập Thu/Chi" flow.
///
/// Budget-spend aggregation matches expenses by category + calendar month, so
/// no budget link is stored on the transaction.
@lazySingleton
class CreateTransactionUseCase {
  CreateTransactionUseCase(
    this._transactionRepository,
    this._walletRepository,
    this._getWalletBookBalance,
    this._conversionService,
  );

  final TransactionRepository _transactionRepository;
  final WalletRepository _walletRepository;
  final GetWalletBookBalanceUseCase _getWalletBookBalance;
  final CurrencyConversionService _conversionService;
  final _pendingWrites =
      <String, Future<Result<TransactionEntity, CcFailure>>>{};

  Future<Result<TransactionEntity, CcFailure>> call(
    CreateTransactionParams params,
  ) => create(params);

  /// The Assistant can provide a stable identity and a final session guard.
  Future<Result<TransactionEntity, CcFailure>> create(
    CreateTransactionParams params, {
    String? transactionId,
    int? expectedWalletAmount,
    bool Function()? canWrite,
  }) async {
    if (transactionId == null) return _create(params);
    final pending = _pendingWrites[transactionId];
    if (pending != null) return pending;
    final save = _create(
      params,
      transactionId: transactionId,
      expectedWalletAmount: expectedWalletAmount,
      canWrite: canWrite,
    );
    _pendingWrites[transactionId] = save;
    try {
      return await save;
    } finally {
      _pendingWrites.remove(transactionId);
    }
  }

  Future<Result<TransactionEntity, CcFailure>> _create(
    CreateTransactionParams params, {
    String? transactionId,
    int? expectedWalletAmount,
    bool Function()? canWrite,
  }) async {
    if (transactionId != null) {
      if (canWrite != null && !canWrite()) {
        return const Error(
          CcValidationFailure(PrjLocaleKeys.assistant_unavailable),
        );
      }
      final existing = await _transactionRepository.getTransactionById(
        transactionId,
      );
      if (existing.isError()) return Error(existing.tryGetError()!);
      if (existing.tryGetSuccess() case final record?) return Success(record);
    }
    if (params.amount <= 0) {
      return const Error(
        CcValidationFailure(
          PrjLocaleKeys.transaction_validation_amount_required,
        ),
      );
    }
    if (params.walletId.isEmpty) {
      return const Error(
        CcValidationFailure(
          PrjLocaleKeys.transaction_validation_wallet_required,
        ),
      );
    }
    if (params.type == 'expense' && params.categoryId.isEmpty) {
      return const Error(
        CcValidationFailure(
          PrjLocaleKeys.transaction_validation_category_required,
        ),
      );
    }
    if (params.type != TransactionType.expense &&
        params.type != TransactionType.income &&
        params.date.isAfter(DateTime.now())) {
      return const Error(
        CcValidationFailure(PrjLocaleKeys.transaction_validation_future_date),
      );
    }

    final walletResult = await _walletRepository.getWallet(params.walletId);
    if (walletResult.isError()) {
      return Error(walletResult.tryGetError()!);
    }
    final wallet = walletResult.tryGetSuccess()!;

    final inputCurrency = CurrencyConstants.currentPrimaryCurrency;
    int finalAmount = params.amount;
    String finalCurrency = wallet.currencyCode;

    if (inputCurrency.toUpperCase() != wallet.currencyCode.toUpperCase()) {
      final convResult = await _conversionService.convertAmount(
        amount: params.amount,
        fromCurrency: inputCurrency,
        toCurrency: wallet.currencyCode,
      );
      if (convResult.isError()) return Error(convResult.tryGetError()!);
      finalAmount = convResult.tryGetSuccess()!;
    }

    if (expectedWalletAmount != null && finalAmount != expectedWalletAmount) {
      return const Error(
        CcValidationFailure(PrjLocaleKeys.assistant_unavailable),
      );
    }

    // Block overspending: an expense can't exceed the wallet's book balance
    // (no negative balances). Income is unrestricted.
    if (params.type == 'expense') {
      final balanceResult = await _getWalletBookBalance(params.walletId);
      if (balanceResult.isError()) {
        return Error(balanceResult.tryGetError()!);
      }
      final availableBalance = balanceResult.tryGetSuccess()!;
      if (finalAmount > availableBalance) {
        return const Error(
          CcValidationFailure(
            PrjLocaleKeys.transaction_validation_insufficient_balance,
          ),
        );
      }
    }

    final transaction = TransactionEntity(
      id: transactionId ?? DateTime.now().microsecondsSinceEpoch.toString(),
      type: params.type,
      amount: finalAmount,
      category: params.categoryLabel,
      categoryId: params.categoryId,
      categoryIconCode: params.categoryIconCode,
      categoryIconFamily: params.categoryIconFamily,
      budgetId: params.budgetId,
      note: params.note,
      date: EntryDate.recordedAt(params.date),
      walletId: params.walletId,
      lat: params.lat,
      lng: params.lng,
      currencyCode: finalCurrency,
    );

    if (canWrite != null && !canWrite()) {
      return const Error(
        CcValidationFailure(PrjLocaleKeys.assistant_unavailable),
      );
    }
    final result = await _transactionRepository.createTransaction(transaction);
    if (result.isError()) {
      return Error(result.tryGetError()!);
    }

    // High Priority Logic: Update updatedAt so this wallet jumps to the front
    // of the horizontal strip on the dashboard.
    await _walletRepository.updateWallet(
      wallet.copyWith(updatedAt: DateTime.now()),
    );

    return Success(transaction);
  }
}
