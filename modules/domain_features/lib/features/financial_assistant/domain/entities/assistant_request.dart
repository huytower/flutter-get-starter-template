/// Financial intent extracted from the current conversation. Only the app
/// decides whether to execute a write.
class AssistantRequest {
  const AssistantRequest({
    this.action,
    this.type,
    this.amount,
    this.currency,
    this.walletId,
    this.destinationWalletId,
    this.categoryId,
    this.investmentWalletId,
    this.liabilityId,
    this.date,
    this.hasTime = false,
    this.note,
    this.evidence,
    this.reply,
    this.hasUnclearEvidence = false,
  });

  final String? action;
  final String? type;
  final int? amount;
  final String? currency;
  final String? walletId;
  final String? destinationWalletId;
  final String? categoryId;
  final String? investmentWalletId;
  final String? liabilityId;
  final DateTime? date;
  final bool hasTime;
  final String? note;
  final String? evidence;
  final String? reply;
  final bool hasUnclearEvidence;

  AssistantRequest withDate(DateTime value) => AssistantRequest(
    action: action,
    type: type,
    amount: amount,
    currency: currency,
    walletId: walletId,
    destinationWalletId: destinationWalletId,
    categoryId: categoryId,
    investmentWalletId: investmentWalletId,
    liabilityId: liabilityId,
    date: value,
    hasTime: hasTime,
    note: note,
  );

  Map<String, Object?> toPrompt() => {
    'action': action,
    'type': type,
    'amount': amount,
    'currency': currency,
    'walletId': walletId,
    'destinationWalletId': destinationWalletId,
    'categoryId': categoryId,
    'investmentWalletId': investmentWalletId,
    'liabilityId': liabilityId,
    'date': date?.toIso8601String(),
    'hasTime': hasTime,
    'note': note,
  };
}
