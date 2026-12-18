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
    this.pickImageSource,
    this.hasImageInput = true,
    this.suggestionColor,
  });

  final Gradient gradient;
  final Color foreground;
  final CcAssistantDraft Function(String text) describeDraft;
  final String confirmLabel;
  final String stopLabel;
  final VoidCallback? onStop;
  final bool hasImageInput;

  /// true selects the camera, false the gallery, and null cancels.
  /// Omit to use the reusable image-source sheet.
  final Future<bool?> Function(BuildContext)? pickImageSource;
  final Color? Function(String)? suggestionColor;
}
