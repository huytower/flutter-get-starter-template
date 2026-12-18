import 'package:cc_sdk_ui/export_cc_sdk_ui.dart';
import 'package:flutter/material.dart';

import '../pages/cc_assistant_message.dart';
import 'cc_assistant_message_bubble.dart';

/// A transient bot reply while the host processes the current request.
class CcAssistantProcessingMessage extends StatelessWidget {
  const CcAssistantProcessingMessage({super.key, required this.stage});

  final String stage;

  @override
  Widget build(BuildContext context) => Semantics(
    liveRegion: true,
    label: stage,
    child: ExcludeSemantics(
      child: CcAssistantMessageBubble(
        hasConversationStyle: true,
        message: CcAssistantMessage(
          '',
          content: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (var index = 0; index < 3; index++) ...[
                if (index > 0) const CcSpaceSM(),
                Container(
                  width: context.respDim(8),
                  height: context.respDim(8),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: context.ccColorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    ),
  );
}
