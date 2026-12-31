import 'package:cc_sdk_ui/export_cc_sdk_ui.dart';
import 'package:flutter/material.dart';

import '../pages/cc_assistant_draft.dart';

class CcAssistantSuggestions extends StatelessWidget {
  const CcAssistantSuggestions({
    super.key,
    required this.suggestions,
    this.colorForLabel,
    required ValueChanged<String> onPick,
  }) : _onPick = onPick,
       _draftSuggestions = const [],
       _onDraftPick = null,
       _hasReservedSpace = false;

  const CcAssistantSuggestions.outlined({
    super.key,
    required List<CcAssistantDraftSuggestion> suggestions,
    this.colorForLabel,
    required ValueChanged<CcAssistantDraftSuggestion>? onPick,
  }) : suggestions = const [],
       _onPick = null,
       _draftSuggestions = suggestions,
       _onDraftPick = onPick,
       _hasReservedSpace = true;

  final Color? Function(String)? colorForLabel;
  final bool _hasReservedSpace;
  final List<({String label, String prompt})> suggestions;
  final ValueChanged<String>? _onPick;
  final List<CcAssistantDraftSuggestion> _draftSuggestions;
  final ValueChanged<CcAssistantDraftSuggestion>? _onDraftPick;

  @override
  Widget build(BuildContext context) {
    final hasOutline = _draftSuggestions.isNotEmpty;
    final items = [
      for (final suggestion in suggestions)
        (
          label: suggestion.label,
          icon: null,
          onTap: () => _onPick!(suggestion.prompt),
        ),
      for (final suggestion in _draftSuggestions)
        (
          label: suggestion.label,
          icon: suggestion.icon,
          onTap: _onDraftPick == null ? null : () => _onDraftPick(suggestion),
        ),
    ];
    if (items.isEmpty && !_hasReservedSpace) return const SizedBox.shrink();
    final scheme = context.ccColorScheme;
    final style = context.ccTextTheme.labelMedium?.copyWith(
      color: scheme.onSurface,
      fontWeight: CcTypographyParams.semiBold,
    );
    final size =
        style?.fontSize ?? context.respFontSize(CcTypographyParams.labelMedium);
    final textHeight =
        MediaQuery.textScalerOf(context).scale(size) * (style?.height ?? 1.3);
    final height = (textHeight + context.respPadding(CcPaddingParams.SPACE_XL))
        .clamp(kMinInteractiveDimension, double.infinity);
    if (items.isEmpty) return SizedBox(width: double.infinity, height: height);
    return CcHorizontalFadeScrollView(
      height: height,
      builder: (controller) => ListView.separated(
        controller: controller,
        scrollDirection: Axis.horizontal,
        itemCount: items.length,
        separatorBuilder: (_, _) => const CcSpaceSM(),
        itemBuilder: (_, index) {
          final (:label, :icon, :onTap) = items[index];
          final accent = colorForLabel?.call(label) ?? scheme.primary;
          final hasLocked = icon == Icons.lock_rounded;
          return Center(
            child: CcLockOverlay(
              hasLocked: hasLocked,
              semanticLabel: label,
              borderRadius: context.brXl,
              child: ActionChip(
                label: Text(label, style: style?.copyWith(color: accent)),
                avatar: icon == null || hasLocked
                    ? null
                    : CcPackIcon(
                        icon,
                        size: context.respIconSize(baseSize: 16),
                        color: scheme.primary,
                      ),
                backgroundColor: hasOutline
                    ? scheme.surface
                    : Color.alphaBlend(
                        scheme.primary.withValues(alpha: 0.09),
                        scheme.surface,
                      ),
                elevation: 0,
                surfaceTintColor: Colors.transparent,
                side: hasOutline
                    ? BorderSide(
                        width: 0.5,
                        color: accent.withValues(alpha: 0.5),
                      )
                    : BorderSide.none,
                shape: const StadiumBorder(),
                labelPadding: EdgeInsets.symmetric(
                  horizontal: context.respPadding(CcPaddingParams.SPACE_SM),
                ),
                onPressed: onTap,
              ),
            ),
          );
        },
      ),
    );
  }
}
