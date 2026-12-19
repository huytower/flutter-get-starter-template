import 'package:cc_sdk_ui/export_cc_sdk_ui.dart';
import 'package:flutter/material.dart';

import '../pages/cc_assistant_message.dart';

class CcAssistantMessageBubble extends StatelessWidget {
  const CcAssistantMessageBubble({
    super.key,
    required this.message,
    this.hasConversationStyle = false,
    this.avatar,
  });

  final CcAssistantMessage message;
  final bool hasConversationStyle;
  final ImageProvider<Object>? avatar;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final isUser = message.hasUser;
      final image = isUser ? null : avatar;
      return Align(
        alignment: isUser
            ? AlignmentDirectional.centerEnd
            : AlignmentDirectional.centerStart,
        child: Padding(
          padding: EdgeInsets.only(
            bottom: context.respPadding(
              hasConversationStyle
                  ? CcPaddingParams.SPACE_MD
                  : CcPaddingParams.SPACE_SM,
            ),
          ),
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxWidth:
                  constraints.maxWidth *
                  (hasConversationStyle && (isUser || message.content == null)
                      ? 0.9
                      : message.widthFactor),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (image != null) ...[
                  ClipRRect(
                    borderRadius: context.brMd,
                    child: Image(
                      image: image,
                      width: context.respDim(32),
                      height: context.respDim(32),
                      fit: BoxFit.contain,
                      excludeFromSemantics: true,
                    ),
                  ),
                  const CcSpaceSM(),
                ],
                Flexible(
                  child: message.footer == null
                      ? _buildBubble(context)
                      : Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            _buildBubble(context),
                            const CcSpaceSM(),
                            message.footer!,
                          ],
                        ),
                ),
              ],
            ),
          ),
        ),
      );
    },
  );

  Widget _buildBubble(BuildContext context) {
    final scheme = context.ccColorScheme;
    final hasUser = message.hasUser;
    final hasCardContent =
        hasConversationStyle && !hasUser && message.content != null;
    final primary = hasConversationStyle
        ? scheme.primary
        : scheme.primaryContainer;
    final onPrimary = hasConversationStyle
        ? scheme.onPrimary
        : scheme.onPrimaryContainer;
    if (hasConversationStyle &&
        !hasUser &&
        message.content == null &&
        message.action == null) {
      return Padding(
        padding: EdgeInsets.symmetric(
          horizontal: context.respPadding(CcPaddingParams.SPACE_MD),
          vertical: context.respPadding(CcPaddingParams.SPACE_XS),
        ),
        child: Text(
          message.text,
          style: context.ccTextTheme.bodyMedium?.copyWith(
            color: scheme.onSurfaceVariant,
          ),
        ),
      );
    }
    return DecoratedBox(
      decoration: BoxDecoration(
        color: hasUser
            ? primary
            : hasConversationStyle
            ? scheme.surface
            : scheme.surfaceContainerLow,
        borderRadius: hasConversationStyle ? context.brXl : context.brLg,
      ),
      child: Padding(
        padding: EdgeInsets.symmetric(
          horizontal: context.respPadding(CcPaddingParams.SPACE_MD),
          vertical: context.respPadding(
            hasConversationStyle && !hasCardContent
                ? CcPaddingParams.SPACE_MD
                : CcPaddingParams.SPACE_SM,
          ),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            message.content ??
                Text(
                  message.text,
                  style: context.ccTextTheme.bodyMedium?.copyWith(
                    color: hasUser ? onPrimary : scheme.onSurface,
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
    );
  }
}
