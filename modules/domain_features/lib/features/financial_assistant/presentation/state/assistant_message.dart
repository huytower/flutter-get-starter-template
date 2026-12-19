import '../../../../core/domain/entities/transaction_entity.dart';

class AssistantMessage {
  const AssistantMessage(
    this.text, {
    this.hasUser = false,
    this.hasDuplicate = false,
    this.transaction,
    this.verifiedWalletName,
    this.verifiedAssetName,
  });

  final String text;
  final bool hasUser;
  final bool hasDuplicate;
  final TransactionEntity? transaction;
  final String? verifiedWalletName;
  final String? verifiedAssetName;
}
