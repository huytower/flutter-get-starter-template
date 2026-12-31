import 'package:cc_sdk_data/export_cc_sdk_data.dart';
import 'package:domain_features/core/constant/currency_constants.dart';
import 'package:domain_features/core/domain/entities/transaction_entity.dart';
import 'package:domain_features/core/domain/entities/wallet_entity.dart';
import 'package:domain_features/core/domain/services/entry_date.dart';
import 'package:domain_features/core/exchange_rates/currency_conversion_service.dart';
import 'package:injectable/injectable.dart';
import 'package:message/export_message.dart';
import 'package:multiple_result/multiple_result.dart';

import '../../../wallet/domain/repositories/wallet_repository.dart';
import '../../../wallet/domain/usecases/get_wallet_book_balance_usecase.dart';
import '../repositories/transaction_repository.dart';

class CreateWalletTransferParams {
  final String sourceWalletId;
  final String destinationWalletId;
  final int amount;
  final String categoryLabel;
  final DateTime date;
  final String note;
  final String? transactionId;
  final int? expectedSourceAmount;
  final int? expectedDestinationAmount;
  final bool Function()? canWrite;

  const CreateWalletTransferParams({
    required this.sourceWalletId,
    required this.destinationWalletId,
    required this.amount,
    required this.categoryLabel,
    required this.date,
    this.note = '',
    this.transactionId,
    this.expectedSourceAmount,
    this.expectedDestinationAmount,
    this.canWrite,
  });
}

@lazySingleton
class CreateWalletTransferUseCase {
  CreateWalletTransferUseCase(
    this._transactionRepository,
    this._walletRepository,
    this._getWalletBookBalance,
    this._conversionService,
  );

  final TransactionRepository _transactionRepository;
  final WalletRepository _walletRepository;
  final GetWalletBookBalanceUseCase _getWalletBookBalance;
  final CurrencyConversionService _conversionService;

  Future<Result<void, CcFailure>> call(
    CreateWalletTransferParams params,
  ) async {
    if (params.amount <= 0) {
      return const Error(
        CcValidationFailure('transaction.validation.amount_required'),
      );
    }
    if (params.sourceWalletId.isEmpty || params.destinationWalletId.isEmpty) {
      return const Error(
        CcValidationFailure('transaction.validation.wallet_required'),
      );
    }
    if (params.sourceWalletId == params.destinationWalletId) {
      return const Error(
        CcValidationFailure(
          'transaction.validation.transfer_wallets_different',
        ),
      );
    }
    if (params.date.isAfter(DateTime.now())) {
      return const Error(
        CcValidationFailure('transaction.validation.future_date'),
      );
    }

    final sourceResult = await _walletRepository.getWallet(
      params.sourceWalletId,
    );
    if (sourceResult.isError()) return Error(sourceResult.tryGetError()!);
    final destinationResult = await _walletRepository.getWallet(
      params.destinationWalletId,
    );
    if (destinationResult.isError()) {
      return Error(destinationResult.tryGetError()!);
    }

    final source = sourceResult.tryGetSuccess()!;
    final destination = destinationResult.tryGetSuccess()!;
    if (source.type == WalletType.investment ||
        destination.type == WalletType.investment) {
      return const Error(
        CcValidationFailure('transaction.validation.transfer_liquid_wallets'),
      );
    }

    final sourceConversion = await _convertAmount(
      params.amount,
      source.currencyCode,
    );
    if (sourceConversion.isError())
      return Error(sourceConversion.tryGetError()!);
    final sourceAmount = sourceConversion.tryGetSuccess()!;
    final destinationConversion = await _convertAmount(
      params.amount,
      destination.currencyCode,
    );
    if (destinationConversion.isError())
      return Error(destinationConversion.tryGetError()!);
    final destinationAmount = destinationConversion.tryGetSuccess()!;
    if (params.expectedSourceAmount != null &&
            params.expectedSourceAmount != sourceAmount ||
        params.expectedDestinationAmount != null &&
            params.expectedDestinationAmount != destinationAmount) {
      return const Error(
        CcValidationFailure(PrjLocaleKeys.assistant_verify_pending),
      );
    }
    final balanceResult = await _getWalletBookBalance(source.id);
    if (balanceResult.isError()) return Error(balanceResult.tryGetError()!);
    final currentBookBal = balanceResult.tryGetSuccess()!;

    if (sourceAmount > currentBookBal) {
      return const Error(
        CcValidationFailure('transaction.validation.insufficient_balance'),
      );
    }

    if (params.canWrite?.call() == false) {
      return const Error(
        CcValidationFailure(PrjLocaleKeys.assistant_cancelled),
      );
    }
    final transferId =
        params.transactionId ??
        DateTime.now().microsecondsSinceEpoch.toString();
    final recordedAt = EntryDate.recordedAt(params.date);
    final sourceLeg = TransactionEntity(
      id: params.transactionId ?? '${transferId}_out',
      type: TransactionType.transferOut,
      amount: sourceAmount,
      category: params.categoryLabel,
      date: recordedAt,
      walletId: source.id,
      transferId: transferId,
      currencyCode: source.currencyCode,
      note: params.note,
    );
    final destinationLeg = TransactionEntity(
      id: '${transferId}_in',
      type: TransactionType.transferIn,
      amount: destinationAmount,
      category: params.categoryLabel,
      date: recordedAt,
      walletId: destination.id,
      transferId: transferId,
      currencyCode: destination.currencyCode,
      note: params.note,
    );

    final saved = await _transactionRepository.saveTransactions([
      sourceLeg,
      destinationLeg,
    ], canWrite: params.canWrite);
    if (saved.isError()) return saved;

    await _walletRepository.updateWallet(
      source.copyWith(updatedAt: DateTime.now()),
    );
    await _walletRepository.updateWallet(
      destination.copyWith(updatedAt: DateTime.now()),
    );
    return const Success(null);
  }

  Future<Result<int, CcFailure>> _convertAmount(
    int amount,
    String currencyCode,
  ) async {
    if (CurrencyConstants.currentPrimaryCurrency.toUpperCase() ==
        currencyCode.toUpperCase()) {
      return Success(amount);
    }
    final result = await _conversionService.convertAmount(
      amount: amount,
      fromCurrency: CurrencyConstants.currentPrimaryCurrency,
      toCurrency: currencyCode,
    );
    return result;
  }
}
