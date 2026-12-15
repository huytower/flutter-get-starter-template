import '../../../../core/domain/entities/transaction_entity.dart';

class AssistantMessage {
  const AssistantMessage(
    this.text, {
    this.hasUser = false,
    this.transaction,
    this.verifiedWalletName,
  });

  final String text;
  final bool hasUser;
  final TransactionEntity? transaction;
  final String? verifiedWalletName;
}
