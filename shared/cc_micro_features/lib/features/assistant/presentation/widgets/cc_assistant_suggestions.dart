import 'package:cc_sdk_ui/export_cc_sdk_ui.dart';
import 'package:flutter/material.dart';

class CcAssistantSuggestions extends StatelessWidget {
  const CcAssistantSuggestions({
    super.key,
    required this.suggestions,
    required this.onPick,
  });

  final List<({String label, String prompt})> suggestions;
  final ValueChanged<String> onPick;

  @override
  Widget build(BuildContext context) {
    if (suggestions.isEmpty) return const SizedBox.shrink();
    final scheme = context.ccColorScheme;
    final style = context.ccTextTheme.labelMedium?.copyWith(
      color: scheme.onSurface,
      fontWeight: CcTypographyParams.semiBold,
    );
    final size =
        style?.fontSize ?? context.respFontSize(CcTypographyParams.labelMedium);
    final textHeight =
        MediaQuery.textScalerOf(context).scale(size) * (style?.height ?? 1.3);
    return CcHorizontalFadeScrollView(
      height: (textHeight + context.respPadding(CcPaddingParams.SPACE_XL))
          .clamp(kMinInteractiveDimension, double.infinity),
      builder: (controller) => ListView.separated(
        controller: controller,
        scrollDirection: Axis.horizontal,
        itemCount: suggestions.length,
        separatorBuilder: (_, _) => const CcSpaceSM(),
        itemBuilder: (_, index) {
          final (:label, :prompt) = suggestions[index];
          return Center(
            child: ActionChip(
              label: Text(label, style: style),
              backgroundColor: Color.alphaBlend(
                scheme.primary.withValues(alpha: 0.09),
                scheme.surface,
              ),
              side: BorderSide.none,
              shape: RoundedRectangleBorder(borderRadius: context.brLg),
              labelPadding: EdgeInsets.symmetric(
                horizontal: context.respPadding(CcPaddingParams.SPACE_SM),
              ),
              onPressed: () => onPick(prompt),
            ),
          );
        },
      ),
    );
  }
}
