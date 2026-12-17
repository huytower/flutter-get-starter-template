import 'package:cc_sdk_ui/export_cc_sdk_ui.dart';
import 'package:flutter/material.dart';

/// Local feedback about the unsent text. Only the host validates a submission.
class CcAssistantDraft {
  const CcAssistantDraft({
    this.progress,
    this.suggestions = const [],
    this.statusAction,
    this.statusLabel,
    this.quickValues = const [],
    this.choices = const [],
    this.replacementText,
    this.suggestionColor,
  });

  final ({int filled, int total, String label})? progress;
  final List<CcAssistantDraftSuggestion> suggestions;
  final CcAssistantDraftSuggestion? statusAction;
  final String? statusLabel;
  final String? replacementText;
  final Color? suggestionColor;
  final List<
    ({
      String id,
      String label,
      String detail,
      bool hasEnabled,
      CcAssistantDraftSuggestion selection,
    })
  >
  choices;
  final List<CcQuickValue<CcAssistantDraftSuggestion>> quickValues;
}

typedef CcAssistantDraftSuggestion = ({
  String label,
  IconData? icon,
  Future<String?> Function(BuildContext context) apply,
});
