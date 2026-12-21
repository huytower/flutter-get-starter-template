import 'package:cc_sdk_data/export_cc_sdk_data.dart';
import 'package:domain_features/core/domain/entities/transaction_entity.dart';
import 'package:multiple_result/multiple_result.dart';

abstract class TransactionRepository {
  Future<Result<List<TransactionEntity>, CcFailure>> getListTransactions();

  /// Returns the record, including its tombstone, or null when it is missing.
  Future<Result<TransactionEntity?, CcFailure>> getTransactionById(String id);

  Future<Result<List<TransactionEntity>, CcFailure>> getTransactions(
    CcPaginationRequest request, {
    String? type,
  });

  /// Commits related legs together before requesting cloud sync.
  Future<Result<void, CcFailure>> saveTransactions(
    List<TransactionEntity> transactions, {
    bool Function()? canWrite,
  });

  Future<Result<void, CcFailure>> createTransaction(
    TransactionEntity transaction,
  );

  /// Overwrites a previously recorded transaction (same [TransactionEntity.id]).
  Future<Result<void, CcFailure>> updateTransaction(
    TransactionEntity transaction,
  );

  Future<Result<void, CcFailure>> deleteTransaction(String id);

  /// Soft-deletes every transaction (income and expense) of a wallet.
  Future<Result<void, CcFailure>> softDeleteByWallet(String walletId);

  /// Soft-deletes the transactions with the given [ids].
  Future<Result<void, CcFailure>> softDeleteByIds(List<String> ids);

  /// Transactions belonging to a wallet.
  Future<Result<List<TransactionEntity>, CcFailure>> getTransactionsByWallet(
    String walletId,
  );

  /// Transactions linked to a liability (initiation + repay/collect legs).
  Future<Result<List<TransactionEntity>, CcFailure>> getTransactionsByLiability(
    String liabilityId,
  );

  /// Transactions counting against a budget.
  Future<Result<List<TransactionEntity>, CcFailure>> getTransactionsByBudget(
    String budgetId,
  );

  /// Transactions within an inclusive [start]..[end] date range.
  Future<Result<List<TransactionEntity>, CcFailure>> getTransactionsByPeriod(
    DateTime start,
    DateTime end,
  );
}
