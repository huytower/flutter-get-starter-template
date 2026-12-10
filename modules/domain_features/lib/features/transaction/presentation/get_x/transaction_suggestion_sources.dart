import 'package:cc_sdk/export_cc_sdk.dart' hide getIt;
import 'package:cc_sdk_data/export_cc_sdk_data.dart';
import 'package:domain_features/core/contracts/user_level_provider.dart';
import 'package:domain_features/core/domain/entities/transaction_entity.dart';
import 'package:injectable/injectable.dart';
import 'package:multiple_result/multiple_result.dart';

import '../../domain/repositories/transaction_repository.dart';
import '../../domain/usecases/get_monthly_recurring_match_usecase.dart';

/// What the expense form's smart suggestions read from outside the form: the
/// user's level, where the device is, and the month's recurring bill.
@injectable
class TransactionSuggestionSources {
  TransactionSuggestionSources(
    this._userLevel,
    this._location,
    this._recurringMatch,
    this._transactions,
  );

  final UserLevelProvider _userLevel;
  final CcLocationService _location;
  final GetMonthlyRecurringMatchUseCase _recurringMatch;
  final TransactionRepository _transactions;

  /// Whether the user's level unlocks the AI-gated suggestions.
  bool get hasSmartAccess => _userLevel.status.canUseAiSmartEntry;

  Future<CcGeoPosition?> currentPosition() => _location.getCurrentPosition();

  Future<CcGeoPosition?> lastKnownPosition() =>
      _location.getLastKnownPosition();

  /// The latest [count] transactions of [type].
  Future<Result<List<TransactionEntity>, CcFailure>> recent(
    String type, {
    int count = 100,
  }) => _transactions.getTransactions(
    CcPaginationRequest(page: 1, itemsPerPage: count),
    type: type,
  );

  /// The transaction of [type] that repeats around this day of the month, if any.
  Future<TransactionEntity?> monthlyBill(String type) async {
    final result = await _recurringMatch.call(type: type);
    return result.tryGetSuccess();
  }
}
