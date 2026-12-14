import 'package:cc_sdk_ui/export_cc_sdk_ui.dart';
import 'package:flutter/material.dart';

import '../pages/cc_assistant_message.dart';

class CcAssistantMessageBubble extends StatelessWidget {
  const CcAssistantMessageBubble({super.key, required this.message});

  final CcAssistantMessage message;

  @override
  Widget build(BuildContext context) {
    final scheme = context.ccColorScheme;
    return Align(
      alignment: message.hasUser
          ? AlignmentDirectional.centerEnd
          : AlignmentDirectional.centerStart,
      child: Padding(
        padding: EdgeInsets.only(
          bottom: context.respPadding(CcPaddingParams.SPACE_SM),
        ),
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: message.hasUser
                ? scheme.primaryContainer
                : scheme.surfaceContainerLow,
            borderRadius: context.brLg,
          ),
          child: Padding(
            padding: EdgeInsets.symmetric(
              horizontal: context.respDim(12),
              vertical: context.respDim(8),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  message.text,
                  style: context.ccTextTheme.bodyMedium?.copyWith(
                    color: message.hasUser
                        ? scheme.onPrimaryContainer
                        : scheme.onSurface,
                  ),
                ),
                if (message.action case final action?)
                  TextButton(
                    onPressed: action.onPressed,
                    child: Text(action.label),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
