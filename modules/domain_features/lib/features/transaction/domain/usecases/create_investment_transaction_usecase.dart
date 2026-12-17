import 'package:cc_sdk_data/export_cc_sdk_data.dart';
import 'package:domain_features/core/constant/currency_constants.dart';
import 'package:domain_features/core/domain/entities/transaction_entity.dart';
import 'package:domain_features/core/domain/entities/wallet_entity.dart';
import 'package:domain_features/core/domain/services/entry_date.dart';
import 'package:domain_features/core/exchange_rates/currency_conversion_service.dart';
import 'package:injectable/injectable.dart';
import 'package:message/prj_locale_keys.dart';
import 'package:multiple_result/multiple_result.dart';

import '../../../wallet/domain/repositories/wallet_repository.dart';
import '../../../wallet/domain/usecases/get_wallet_book_balance_usecase.dart';
import '../entities/create_investment_transaction_params.dart';
import '../entities/investment_direction.dart';
import '../repositories/transaction_repository.dart';

export '../entities/create_investment_transaction_params.dart';

/// Records a Chi ra/Thu vào move against an investment position
/// (`WalletType.investment`), creating the wallet on first contribute when
/// [CreateInvestmentTransactionParams.investmentWalletId] is null.
@lazySingleton
class CreateInvestmentTransactionUseCase {
  CreateInvestmentTransactionUseCase(
    this._transactionRepository,
    this._walletRepository,
    this._getWalletBookBalance,
    this._conversionService,
  );

  final TransactionRepository _transactionRepository;
  final WalletRepository _walletRepository;
  final GetWalletBookBalanceUseCase _getWalletBookBalance;
  final CurrencyConversionService _conversionService;

  Future<Result<WalletEntity, CcFailure>> call(
    CreateInvestmentTransactionParams params,
  ) async {
    if (params.amount <= 0) {
      return const Error(
        CcValidationFailure(
          PrjLocaleKeys.transaction_validation_amount_required,
        ),
      );
    }

    if (params.canWrite?.call() == false)
      return const Error(
        CcValidationFailure(PrjLocaleKeys.assistant_cancelled),
      );
    final walletResult = await _resolveInvestmentWallet(params);
    if (walletResult.isError()) {
      return Error(walletResult.tryGetError()!);
    }
    final investmentWallet = walletResult.tryGetSuccess()!;

    if (params.investmentWalletId != null) {
      if (params.canWrite?.call() == false)
        return const Error(
          CcValidationFailure(PrjLocaleKeys.assistant_cancelled),
        );
      await _walletRepository.updateWallet(
        investmentWallet.copyWith(updatedAt: DateTime.now()),
      );
    }

    if (params.direction == InvestmentDirection.contribute) {
      return _contribute(params, investmentWallet);
    }
    return _recordReturn(params, investmentWallet);
  }

  Future<Result<WalletEntity, CcFailure>> _contribute(
    CreateInvestmentTransactionParams params,
    WalletEntity investmentWallet,
  ) async {
    final liquidWalletId = params.liquidWalletId!;
    final liquidWalletResult = await _walletRepository.getWallet(
      liquidWalletId,
    );
    if (liquidWalletResult.isError()) {
      return Error(liquidWalletResult.tryGetError()!);
    }
    final liquidWallet = liquidWalletResult.tryGetSuccess()!;

    final inputCurrency = CurrencyConstants.currentPrimaryCurrency;
    int finalLiquidAmount = params.amount;
    if (inputCurrency.toUpperCase() !=
        liquidWallet.currencyCode.toUpperCase()) {
      final convResult = await _conversionService.convertAmount(
        amount: params.amount,
        fromCurrency: inputCurrency,
        toCurrency: liquidWallet.currencyCode,
      );
      if (convResult.isError()) return Error(convResult.tryGetError()!);
      finalLiquidAmount = convResult.tryGetSuccess()!;
    }

    final balanceResult = await _getWalletBookBalance(liquidWalletId);
    if (balanceResult.isError()) {
      return Error(balanceResult.tryGetError()!);
    }
    if (finalLiquidAmount > balanceResult.tryGetSuccess()!) {
      return const Error(
        CcValidationFailure(
          PrjLocaleKeys.transaction_validation_insufficient_balance,
        ),
      );
    }

    int finalInvestmentAmount = params.amount;
    if (inputCurrency.toUpperCase() !=
        investmentWallet.currencyCode.toUpperCase()) {
      final convResult = await _conversionService.convertAmount(
        amount: params.amount,
        fromCurrency: inputCurrency,
        toCurrency: investmentWallet.currencyCode,
      );
      if (convResult.isError()) return Error(convResult.tryGetError()!);
      finalInvestmentAmount = convResult.tryGetSuccess()!;
    }

    final linkId =
        params.transactionId ??
        DateTime.now().microsecondsSinceEpoch.toString();
    final legOut = TransactionEntity(
      id: params.transactionId ?? '${linkId}_out',
      type: TransactionType.investmentOut,
      amount: finalLiquidAmount,
      category: params.categoryLabel,
      categoryId: params.categoryId,
      categoryIconCode: params.categoryIconCode,
      categoryIconFamily: params.categoryIconFamily,
      note: params.note,
      date: EntryDate.recordedAt(params.date),
      walletId: liquidWalletId,
      transferId: linkId,
      investmentWalletId: investmentWallet.id,
      currencyCode: liquidWallet.currencyCode,
    );
    final legIn = legOut.copyWith(
      id: '${linkId}_in',
      amount: finalInvestmentAmount,
      walletId: investmentWallet.id,
      type: TransactionType.investmentIn,
      currencyCode: investmentWallet.currencyCode,
    );

    if (params.canWrite?.call() == false)
      return const Error(
        CcValidationFailure(PrjLocaleKeys.assistant_cancelled),
      );
    final outResult = await _transactionRepository.createTransaction(legOut);
    if (outResult.isError()) {
      return Error(outResult.tryGetError()!);
    }

    if (params.canWrite?.call() == false) {
      await _transactionRepository.deleteTransaction(legOut.id);
      return const Error(
        CcValidationFailure(PrjLocaleKeys.assistant_cancelled),
      );
    }
    final inResult = await _transactionRepository.createTransaction(legIn);
    if (inResult.isError()) {
      await _transactionRepository.deleteTransaction(legOut.id);
      return Error(inResult.tryGetError()!);
    }

    return Success(investmentWallet);
  }

  Future<Result<WalletEntity, CcFailure>> _recordReturn(
    CreateInvestmentTransactionParams params,
    WalletEntity investmentWallet,
  ) async {
    final liquidWalletId = params.liquidWalletId!;
    final liquidWalletResult = await _walletRepository.getWallet(
      liquidWalletId,
    );
    if (liquidWalletResult.isError()) {
      return Error(liquidWalletResult.tryGetError()!);
    }
    final liquidWallet = liquidWalletResult.tryGetSuccess()!;

    final inputCurrency = CurrencyConstants.currentPrimaryCurrency;
    int finalLiquidAmount = params.amount;
    if (inputCurrency.toUpperCase() !=
        liquidWallet.currencyCode.toUpperCase()) {
      final convResult = await _conversionService.convertAmount(
        amount: params.amount,
        fromCurrency: inputCurrency,
        toCurrency: liquidWallet.currencyCode,
      );
      if (convResult.isError()) return Error(convResult.tryGetError()!);
      finalLiquidAmount = convResult.tryGetSuccess()!;
    }

    final txn = TransactionEntity(
      id:
          params.transactionId ??
          DateTime.now().microsecondsSinceEpoch.toString(),
      type: TransactionType.investmentReturn,
      amount: finalLiquidAmount,
      category: params.categoryLabel,
      categoryId: params.categoryId,
      categoryIconCode: params.categoryIconCode,
      categoryIconFamily: params.categoryIconFamily,
      note: params.note,
      date: EntryDate.recordedAt(params.date),
      walletId: liquidWalletId,
      investmentWalletId: investmentWallet.id,
      currencyCode: liquidWallet.currencyCode,
    );

    if (params.canWrite?.call() == false)
      return const Error(
        CcValidationFailure(PrjLocaleKeys.assistant_cancelled),
      );
    final result = await _transactionRepository.createTransaction(txn);
    if (result.isError()) {
      return Error(result.tryGetError()!);
    }
    return Success(investmentWallet);
  }

  Future<Result<WalletEntity, CcFailure>> _resolveInvestmentWallet(
    CreateInvestmentTransactionParams params,
  ) async {
    if (params.investmentWalletId != null) {
      return _walletRepository.getWallet(params.investmentWalletId!);
    }

    final newWallet = WalletEntity(
      id: DateTime.now().microsecondsSinceEpoch.toString(),
      name: params.newItemName ?? '',
      balance: 0,
      iconCode: params.categoryIconCode ?? 0,
      type: WalletType.investment,
      categoryId: params.categoryId,
      createdAt: DateTime.now(),
      updatedAt: DateTime.now(),
      currencyCode: CurrencyConstants.currentPrimaryCurrency,
    );
    final addResult = await _walletRepository.addWallet(newWallet);
    if (addResult.isError()) {
      return Error(addResult.tryGetError()!);
    }
    return Success(newWallet);
  }
}
