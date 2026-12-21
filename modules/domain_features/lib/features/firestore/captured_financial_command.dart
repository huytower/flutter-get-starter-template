class CapturedFinancialCommand {
  const CapturedFinancialCommand(
    this.operation,
    this.proposal, {
    this.operationId,
  });

  final Map<String, dynamic> operation;
  final Map<String, dynamic> proposal;
  final String? operationId;
}
