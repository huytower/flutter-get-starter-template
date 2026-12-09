import 'package:injectable/injectable.dart';

import '../../../liability/domain/services/liability_reminder_sync.dart';
import '../../../notification/domain/usecases/check_audit_reminder_usecase.dart';
import '../../../notification/notification_service.dart';

/// What the Profile "Reminders" switch changes beyond its saved value: the
/// notification permission, and every scheduled reminder (weekly audit, loan
/// due dates) being scheduled or cancelled right away.
@injectable
class ReminderSwitchEffects {
  ReminderSwitchEffects(
    this._notificationService,
    this._auditReminder,
    this._liabilityReminders,
  );

  final NotificationService _notificationService;
  final CheckAuditReminderUseCase _auditReminder;
  final LiabilityReminderSync _liabilityReminders;

  /// True when the user allowed notifications (needed for reminders).
  Future<bool> requestPermission() => _notificationService.requestPermission();

  /// Re-schedules (switch on) or cancels (switch off) the reminders. Run it
  /// after the new switch value is saved: both read it from settings.
  Future<void> applySaved() async {
    await _auditReminder();
    await _liabilityReminders.syncAll();
  }
}
