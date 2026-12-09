import 'package:domain_features/core/domain/entities/liability_entity.dart';
import 'package:injectable/injectable.dart';

import '../usecases/get_liability_balances_usecase.dart';
import '../usecases/schedule_liability_reminders_usecase.dart';

/// Brings the scheduled due-date reminders in line with the loans as they are
/// now: a loan with something still owed gets the reminders its schedule asks
/// for (and the Profile switch allows); a settled one gets none.
@lazySingleton
class LiabilityReminderSync {
  LiabilityReminderSync(this._balances, this._schedule);

  final GetLiabilityBalancesUseCase _balances;
  final ScheduleLiabilityRemindersUseCase _schedule;

  /// Re-evaluates every stored loan. Run it when the app opens, after a loan
  /// changes and when the Profile reminder switch changes.
  Future<void> syncAll() async {
    final result = await _balances();
    if (result.isError()) return;

    for (final balance in result.tryGetSuccess()!) {
      final LiabilityEntity liability = balance.liability;
      // A loan rebuilt from transactions has no schedule to remind about.
      if (liability.id.startsWith(syntheticLiabilityIdPrefix)) continue;

      if (balance.hasSettled) {
        await _schedule.cancel(liability.id);
      } else {
        await _schedule(liability);
      }
    }
  }

  /// Removes the reminders of a deleted loan.
  Future<void> cancelFor(Iterable<String> liabilityIds) async {
    for (final id in liabilityIds) {
      await _schedule.cancel(id);
    }
  }
}
