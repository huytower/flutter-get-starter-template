import 'package:domain_features/core/domain/entities/liability_entity.dart';
import 'package:equatable/equatable.dart';

/// How and when a liability is to be repaid, as entered with a new borrowing
/// or lending: the repayment method, its due date(s) and whether to remind.
class LiabilitySchedule extends Equatable {
  const LiabilitySchedule({
    required this.repaymentMethod,
    this.installments,
    this.finalDueDate,
    this.reminderBeforeDueDate = false,
  });

  /// [LiabilityRepaymentMethod] value.
  final String repaymentMethod;
  final List<LiabilityInstallmentEntity>? installments;
  final DateTime? finalDueDate;
  final bool reminderBeforeDueDate;

  @override
  List<Object?> get props => [
    repaymentMethod,
    installments,
    finalDueDate,
    reminderBeforeDueDate,
  ];
}
