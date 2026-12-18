import 'package:cc_sdk_ui/export_cc_sdk_ui.dart';
import 'package:flutter/material.dart';

import '../pages/cc_assistant_composer_options.dart';
import '../pages/cc_assistant_draft.dart';
import 'cc_assistant_choice_rail.dart';
import 'cc_assistant_composer_toolbar.dart';
import 'cc_assistant_icon_button.dart';
import 'cc_assistant_suggestions.dart';

class CcAssistantGuidedComposer extends StatelessWidget {
  const CcAssistantGuidedComposer({
    super.key,
    required this.options,
    required this.editor,
    required this.tools,
    required this.draft,
    required this.onPick,
    this.stage,
    this.hasListening = false,
    this.attachment,
  });

  final CcAssistantComposerOptions options;
  final Widget editor;
  final List<Widget> tools;
  final CcAssistantDraft draft;
  final ValueChanged<CcAssistantDraftSuggestion>? onPick;
  final String? stage;
  final bool hasListening;
  final Widget? attachment;

  @override
  Widget build(BuildContext context) {
    final scheme = context.ccColorScheme;
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: options.gradient,
        borderRadius: BorderRadius.vertical(top: context.brXl.topLeft),
        boxShadow: context.softShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          CcAssistantComposerToolbar(
            foreground: options.foreground,
            tools: tools,
            stage: stage,
            hasListening: hasListening,
            draft: draft,
            statusLabel: draft.statusLabel,
            statusAction: draft.statusAction == null
                ? null
                : CcAssistantIconButton(
                    icon: draft.statusAction!.icon!,
                    label: draft.statusAction!.label,
                    foreground: options.foreground,
                    onPressed: onPick == null
                        ? null
                        : () => onPick!(draft.statusAction!),
                  ),
          ),
          DecoratedBox(
            decoration: BoxDecoration(
              color: scheme.surface,
              borderRadius: BorderRadius.vertical(top: context.brXl.topLeft),
            ),
            child: Padding(
              padding: EdgeInsets.fromLTRB(
                context.respPadding(CcPaddingParams.SPACE_MD),
                0,
                context.respPadding(CcPaddingParams.SPACE_MD),
                MediaQuery.paddingOf(context).bottom,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  ?attachment,
                  editor,
                  Stack(
                    alignment: Alignment.center,
                    children: [
                      CcAssistantSuggestions.outlined(
                        suggestions: draft.suggestions,
                        colorForLabel: (label) =>
                            options.suggestionColor?.call(label) ??
                            draft.suggestionColor,
                        onPick: onPick,
                      ),
                      if (draft.choices.isNotEmpty)
                        Positioned.fill(
                          child: CcAssistantChoiceRail(
                            draft: draft,
                            onPick: onPick,
                          ),
                        ),
                      if (draft.quickValues.isNotEmpty)
                        Positioned.fill(
                          child: Center(
                            child: IgnorePointer(
                              ignoring: onPick == null,
                              child:
                                  CcQuickValueChips<CcAssistantDraftSuggestion>(
                                    items: draft.quickValues,
                                    onSelected: (suggestion) =>
                                        onPick?.call(suggestion),
                                    activeColor: scheme.primary,
                                  ),
                            ),
                          ),
                        ),
                    ],
                  ),
                  const CcSpaceSM(),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
