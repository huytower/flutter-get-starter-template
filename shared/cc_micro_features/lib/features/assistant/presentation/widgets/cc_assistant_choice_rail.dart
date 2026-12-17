import 'package:cc_sdk_ui/export_cc_sdk_ui.dart';
import 'package:flutter/material.dart';

import '../pages/cc_assistant_draft.dart';
import 'cc_assistant_icon_button.dart';

class CcAssistantChoiceRail extends StatefulWidget {
  const CcAssistantChoiceRail({super.key, required this.draft, this.onPick});
  final CcAssistantDraft draft;
  final ValueChanged<CcAssistantDraftSuggestion>? onPick;

  @override
  State<CcAssistantChoiceRail> createState() => _CcAssistantChoiceRailState();
}

class _CcAssistantChoiceRailState extends State<CcAssistantChoiceRail> {
  final _expanded = <String>{};

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    scrollDirection: Axis.horizontal,
    child: Row(
      children: [
        for (final choice in widget.draft.choices) ...[
          DecoratedBox(
            decoration: BoxDecoration(
              color: context.ccColorScheme.surface,
              borderRadius: context.brXl,
              border: Border.all(
                width: 0.5,
                color:
                    (widget.draft.suggestionColor ??
                            context.ccColorScheme.primary)
                        .withValues(alpha: 0.5),
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextButton(
                  onPressed: widget.onPick == null || !choice.hasEnabled
                      ? null
                      : () => widget.onPick!(choice.selection),
                  child: Text(
                    _expanded.contains(choice.id)
                        ? '${choice.label} · ${choice.detail}'
                        : choice.label,
                    style: context.ccTextTheme.labelMedium?.copyWith(
                      color: choice.hasEnabled
                          ? context.ccColorScheme.onSurface
                          : context.ccColorScheme.outline,
                    ),
                  ),
                ),
                CcAssistantIconButton(
                  icon: _expanded.contains(choice.id)
                      ? Icons.chevron_left_rounded
                      : Icons.chevron_right_rounded,
                  label: _expanded.contains(choice.id)
                      ? MaterialLocalizations.of(context).expandedIconTapHint
                      : MaterialLocalizations.of(context).collapsedIconTapHint,
                  onPressed: () => setState(() {
                    if (!_expanded.remove(choice.id)) _expanded.add(choice.id);
                  }),
                ),
              ],
            ),
          ),
          const CcSpaceSM(),
        ],
      ],
    ),
  );
}
