import 'package:domain_features/core/domain/entities/liability_entity.dart';
import 'package:easy_localization/easy_localization.dart' as el;
import 'package:injectable/injectable.dart';
import 'package:message/prj_locale_keys.dart';

import '../../../notification/notification_service.dart';
import '../../../notification/reminder_ids.dart';
import '../../../profile/domain/repositories/profile_repository.dart';

/// Schedules the due-date reminder notifications of a loan:
/// - Installment: one reminder per installment, 1 day before its due date.
/// - Lump sum: three reminders before the final due date — 30 days, 7 days and
///   1 day ahead.
///
/// A reminder is scheduled only when the user turned reminders on in Profile
/// **and** on the loan itself ([LiabilityEntity.reminderBeforeDueDate]). Every
/// call first removes the reminders the loan had, so changing or switching off
/// a schedule never leaves a stale one behind. Dates already in the past are
/// skipped by [NotificationService.scheduleAt].
@lazySingleton
class ScheduleLiabilityRemindersUseCase {
  ScheduleLiabilityRemindersUseCase(
    this._notificationService,
    this._profileRepository,
  );

  final NotificationService _notificationService;
  final ProfileRepository _profileRepository;

  static const _hour = 9;

  /// The notifications of one loan share this payload, so they can be found
  /// again whatever their count.
  static String payloadOf(String liabilityId) => 'liability:$liabilityId';

  /// When each reminder of [liability] is due: the due date it names and how
  /// long before it the reminder fires.
  static List<(DateTime dueDate, Duration leadTime)> planOf(
    LiabilityEntity liability,
  ) {
    if (liability.hasInstallment) {
      return (liability.installments ?? const [])
          .map((i) => (i.dueDate, const Duration(days: 1)))
          .toList();
    }
    final finalDueDate = liability.finalDueDate;
    if (finalDueDate == null) return const [];
    return [
      (finalDueDate, const Duration(days: 30)),
      (finalDueDate, const Duration(days: 7)),
      (finalDueDate, const Duration(days: 1)),
    ];
  }

  /// Replaces the reminders of [liability] with the ones its schedule needs.
  Future<void> call(LiabilityEntity liability) async {
    await cancel(liability.id);

    final settings = await _profileRepository.getSettings();
    if (!settings.reminderEnabled || !liability.reminderBeforeDueDate) return;

    final plan = planOf(liability);
    for (var i = 0; i < plan.length; i++) {
      final (dueDate, leadTime) = plan[i];
      final fireDate = dueDate.subtract(leadTime);

      await _notificationService.scheduleAt(
        id: ReminderIds.liabilityReminder(liability.id, i),
        title: el.tr(PrjLocaleKeys.notification_loan_due_title),
        body: el.tr(
          PrjLocaleKeys.notification_loan_due_body,
          namedArgs: {
            'date': '${dueDate.day}/${dueDate.month}/${dueDate.year}',
          },
        ),
        dateTime: DateTime(fireDate.year, fireDate.month, fireDate.day, _hour),
        payload: payloadOf(liability.id),
      );
    }
  }

  /// Removes every reminder of the loan [liabilityId].
  Future<void> cancel(String liabilityId) =>
      _notificationService.cancelByPayload(payloadOf(liabilityId));
}
