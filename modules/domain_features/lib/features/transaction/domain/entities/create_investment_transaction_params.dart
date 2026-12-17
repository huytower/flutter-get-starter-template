import 'investment_direction.dart';

/// Input for [CreateInvestmentTransactionUseCase].
class CreateInvestmentTransactionParams {
  final InvestmentDirection direction;
  final String? transactionId;
  final bool Function()? canWrite;

  /// The real (cash/bank/ewallet/emergency fund) wallet involved. Required
  /// for both directions: for [contribute] capital leaves this wallet; for
  /// [returnProfit] the recorded profit is credited to this wallet (real
  /// money should land somewhere spendable, not inside the abstract
  /// investment position).
  final String? liquidWalletId;

  /// An existing investment position (`WalletType.investment`). Required
  /// unless [newItemName] is given (contribute only).
  final String? investmentWalletId;

  /// Name for a brand-new investment position, created on first contribute.
  final String? newItemName;

  final String categoryId;
  final String categoryLabel;
  final int? categoryIconCode;
  final String? categoryIconFamily;

  final int amount;
  final String? note;
  final DateTime date;

  const CreateInvestmentTransactionParams({
    required this.direction,
    this.transactionId,
    this.canWrite,
    this.liquidWalletId,
    this.investmentWalletId,
    this.newItemName,
    required this.categoryId,
    required this.categoryLabel,
    this.categoryIconCode,
    this.categoryIconFamily,
    required this.amount,
    this.note,
    required this.date,
  });
}
