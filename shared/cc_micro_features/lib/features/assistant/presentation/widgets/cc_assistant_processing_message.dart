import 'package:flutter/material.dart';

import '../pages/cc_assistant_message.dart';
import 'cc_assistant_message_bubble.dart';
import 'cc_assistant_pulse_dots.dart';

/// A transient bot reply while the host processes the current request.
class CcAssistantProcessingMessage extends StatelessWidget {
  const CcAssistantProcessingMessage({
    super.key,
    required this.stage,
    this.colors,
  }) : assert(colors == null || colors.length > 0);

  final String stage;
  final List<Color>? colors;

  @override
  Widget build(BuildContext context) => Semantics(
    liveRegion: true,
    label: stage,
    child: ExcludeSemantics(
      child: CcAssistantMessageBubble(
        hasConversationStyle: true,
        message: CcAssistantMessage(
          '',
          content: CcAssistantPulseDots(colors: colors),
        ),
      ),
    ),
  );
}
