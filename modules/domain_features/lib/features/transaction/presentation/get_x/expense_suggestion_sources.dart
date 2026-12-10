import 'package:cc_sdk/export_cc_sdk.dart' hide getIt;
import 'package:domain_features/core/contracts/user_level_provider.dart';
import 'package:domain_features/core/domain/entities/transaction_entity.dart';
import 'package:injectable/injectable.dart';

import '../../domain/usecases/get_monthly_recurring_match_usecase.dart';

/// What the expense form's smart suggestions read from outside the form: the
/// user's level, where the device is, and the month's recurring bill.
@injectable
class ExpenseSuggestionSources {
  ExpenseSuggestionSources(
    this._userLevel,
    this._location,
    this._recurringMatch,
  );

  final UserLevelProvider _userLevel;
  final CcLocationService _location;
  final GetMonthlyRecurringMatchUseCase _recurringMatch;

  /// Whether the user's level unlocks the AI-gated suggestions.
  bool get hasSmartAccess => _userLevel.status.canUseAiSmartEntry;

  Future<CcGeoPosition?> currentPosition() => _location.getCurrentPosition();

  Future<CcGeoPosition?> lastKnownPosition() =>
      _location.getLastKnownPosition();

  /// The expense that repeats around this day of the month, if any.
  Future<TransactionEntity?> monthlyBill() async {
    final result = await _recurringMatch.call(type: TransactionType.expense);
    return result.tryGetSuccess();
  }
}
