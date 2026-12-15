import 'package:flutter/material.dart';

import 'cc_assistant_draft.dart';

/// Presentation options supplied by a host for its guided chat composer.
class CcAssistantComposerOptions {
  const CcAssistantComposerOptions({
    required this.gradient,
    required this.foreground,
    required this.describeDraft,
    required this.confirmLabel,
    required this.stopLabel,
    this.onStop,
  });

  final Gradient gradient;
  final Color foreground;
  final CcAssistantDraft Function(String text) describeDraft;
  final String confirmLabel;
  final String stopLabel;
  final VoidCallback? onStop;
}
