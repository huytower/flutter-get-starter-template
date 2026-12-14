import 'package:flutter/foundation.dart';

import 'cc_assistant_message.dart';

class CcAssistantViewState {
  const CcAssistantViewState({
    this.messages = const [],
    this.suggestions = const [],
    this.revisionSuggestions = const [],
    this.progress,
    this.continueAction,
    this.retryAction,
  });

  final List<CcAssistantMessage> messages;
  final List<({String label, String prompt})> suggestions;
  final List<({String label, String prompt})> revisionSuggestions;
  final String? progress;
  final ({String label, VoidCallback? onPressed})? continueAction;
  final ({String label, VoidCallback? onPressed})? retryAction;
}
