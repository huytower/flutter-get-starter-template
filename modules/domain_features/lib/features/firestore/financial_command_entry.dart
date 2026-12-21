import 'dart:convert';

/// A durable request identity. Rejections preserve the proposal for review.
class FinancialCommandEntry {
  const FinancialCommandEntry({
    required this.id,
    required this.request,
    this.proposal = const {},
    this.result,
  });

  factory FinancialCommandEntry.fromJson(Map<String, dynamic> value) =>
      FinancialCommandEntry(
        id: value['id'] as String,
        request: Map<String, dynamic>.from(value['request'] as Map),
        proposal: Map<String, dynamic>.from(value['proposal'] as Map? ?? {}),
        result: value['result'] == null
            ? null
            : Map<String, dynamic>.from(value['result'] as Map),
      );

  final String id;
  final Map<String, dynamic> request;
  final Map<String, dynamic> proposal;
  final Map<String, dynamic>? result;
  bool get hasRejected => result?['status'] == 'rejected';
  bool get hasAccepted => result?['status'] == 'accepted';
  bool get hasPending => result == null;

  FinancialCommandEntry complete(Map<String, dynamic> value) =>
      FinancialCommandEntry(
        id: id,
        request: request,
        proposal: proposal,
        result: value,
      );

  Map<String, dynamic> toJson() => {
    'id': id,
    'request': request,
    'proposal': proposal,
    if (result != null) 'result': result,
  };
  String encode() => jsonEncode(toJson());
}
