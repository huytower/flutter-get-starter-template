import 'package:flutter/material.dart';

/// Local feedback about the unsent text. Only the host validates a submission.
class CcAssistantDraft {
  const CcAssistantDraft({
    this.progress,
    this.suggestions = const [],
    this.statusAction,
  });

  final ({int filled, int total, String label})? progress;
  final List<CcAssistantDraftSuggestion> suggestions;
  final CcAssistantDraftSuggestion? statusAction;
}

typedef CcAssistantDraftSuggestion = ({
  String label,
  IconData? icon,
  Future<String?> Function(BuildContext context) apply,
});
