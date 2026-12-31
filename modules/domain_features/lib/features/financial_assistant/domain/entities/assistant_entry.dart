import '../../../../core/domain/entities/category_entity.dart';
import '../../../../core/domain/entities/wallet_entity.dart';
import '../../../liability/domain/entities/liability_balance_entity.dart';

class AssistantEntry {
  const AssistantEntry({
    this.type,
    this.investment,
    this.investmentAmount,
    this.liability,
    this.destination,
    this.destinationAmount,
    required this.wallet,
    required this.category,
    required this.date,
    required this.bookAmount,
    required this.walletAmount,
    required this.hasTime,
    required this.note,
  });

  final String? type;
  String get transactionType => type ?? category.type;
  final WalletEntity? investment;
  final int? investmentAmount;
  final LiabilityBalanceEntity? liability;
  final WalletEntity? destination;
  final int? destinationAmount;
  final WalletEntity wallet;
  final CategoryEntity category;
  final DateTime date;
  final int bookAmount;
  final int walletAmount;
  final bool hasTime;
  final String note;
}
