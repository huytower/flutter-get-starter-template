import 'package:domain_features/core/domain/entities/liability_entity.dart';
import 'package:domain_features/features/liability/domain/usecases/schedule_liability_reminders_usecase.dart';
import 'package:domain_features/features/notification/reminder_ids.dart';
import 'package:flutter_test/flutter_test.dart';

LiabilityEntity _loan({
  String method = LiabilityRepaymentMethod.lumpSum,
  DateTime? finalDueDate,
  List<LiabilityInstallmentEntity>? installments,
}) => LiabilityEntity(
  id: 'loan',
  direction: LiabilityDirection.borrow,
  principalAmount: 1000,
  categoryId: 'cat',
  categoryLabel: 'Bank loan',
  walletId: 'cash',
  repaymentMethod: method,
  finalDueDate: finalDueDate,
  installments: installments,
  createdAt: DateTime.utc(2026),
  updatedAt: DateTime.utc(2026),
);

void main() {
  test('a lump sum is reminded 30 days, 7 days and 1 day ahead', () {
    final due = DateTime.utc(2027, 3, 1);
    final plan = ScheduleLiabilityRemindersUseCase.planOf(
      _loan(finalDueDate: due),
    );

    expect(plan.map((p) => p.$1), everyElement(due));
    expect(plan.map((p) => p.$2), const [
      Duration(days: 30),
      Duration(days: 7),
      Duration(days: 1),
    ]);
  });

  test('a lump sum without a due date has nothing to remind about', () {
    expect(ScheduleLiabilityRemindersUseCase.planOf(_loan()), isEmpty);
  });

  test('each installment is reminded one day ahead', () {
    final loan = _loan(
      method: LiabilityRepaymentMethod.installment,
      installments: [
        LiabilityInstallmentEntity(
          dueDate: DateTime.utc(2027, 1, 5),
          amount: 1,
        ),
        LiabilityInstallmentEntity(
          dueDate: DateTime.utc(2027, 2, 5),
          amount: 1,
        ),
      ],
    );

    final plan = ScheduleLiabilityRemindersUseCase.planOf(loan);

    expect(plan.map((p) => p.$1), [
      DateTime.utc(2027, 1, 5),
      DateTime.utc(2027, 2, 5),
    ]);
    expect(plan.map((p) => p.$2), everyElement(const Duration(days: 1)));
  });

  test('reminder ids of different loans and slots never collide', () {
    final ids = {
      for (final loan in ['a', 'b', 'c'])
        for (var i = 0; i < 12; i++) ReminderIds.liabilityReminder(loan, i),
    };
    expect(ids, hasLength(36));
  });
}
