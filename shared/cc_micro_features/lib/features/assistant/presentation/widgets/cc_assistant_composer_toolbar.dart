import 'package:cc_sdk_ui/export_cc_sdk_ui.dart';
import 'package:easy_localization/easy_localization.dart' as el;
import 'package:flutter/material.dart';

import '../../../../l10n/cc_mf_locale_keys.dart';
import '../pages/cc_assistant_draft.dart';
import 'cc_assistant_pulse_dots.dart';

class CcAssistantComposerToolbar extends StatelessWidget {
  const CcAssistantComposerToolbar({
    super.key,
    required this.foreground,
    required this.tools,
    this.stage,
    this.hasListening = false,
    this.draft,
    this.statusAction,
    this.statusLabel,
  });

  final Widget? statusAction;
  final String? statusLabel;
  final Color foreground;
  final List<Widget> tools;
  final String? stage;
  final bool hasListening;
  final CcAssistantDraft? draft;

  @override
  Widget build(BuildContext context) {
    final status = _buildStatus(context);
    return Padding(
      padding: EdgeInsetsDirectional.only(
        start: context.respPadding(CcPaddingParams.SPACE_SM),
        end: context.respPadding(CcPaddingParams.SPACE_XS),
        bottom: context.respPadding(CcPaddingParams.SPACE_XS),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final toolWidth = (kMinInteractiveDimension * tools.length).clamp(
            0.0,
            constraints.maxWidth * 0.48,
          );
          return SizedBox(
            height: kMinInteractiveDimension,
            child: Row(
              children: [
                Expanded(child: status ?? const SizedBox.shrink()),
                const CcSpaceXS(),
                SizedBox(
                  width: toolWidth,
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: AlignmentDirectional.centerEnd,
                    child: Row(mainAxisSize: MainAxisSize.min, children: tools),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget? _buildStatus(BuildContext context) {
    final progress =
        draft?.progress ??
        (hasListening ? (filled: 0, total: 0, label: '') : null);
    final textStyle = context.ccTextTheme.labelMedium?.copyWith(
      color: foreground,
    );
    if (stage case final label?) {
      return Semantics(
        liveRegion: true,
        child: Row(
          children: [
            SizedBox(width: context.respIconSize(baseSize: 20)),
            const CcSpaceSM(),
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Tooltip(
                    message: label,
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: AlignmentDirectional.centerStart,
                      child: Text(label, maxLines: 1, style: textStyle),
                    ),
                  ),
                  const CcSpaceXS(),
                  FractionallySizedBox(
                    widthFactor: 0.5,
                    alignment: AlignmentDirectional.centerStart,
                    child: LinearProgressIndicator(
                      minHeight: context.respDim(3),
                      color: foreground,
                      backgroundColor: foreground.withValues(alpha: 0.28),
                      value: MediaQuery.disableAnimationsOf(context) ? 1 : null,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      );
    }
    if (progress == null) return null;
    final label = hasListening
        ? el.tr(CcMfLocaleKeys.assistant_listening)
        : progress.label;
    return Semantics(
      label: label,
      excludeSemantics: true,
      child: Row(
        children: [
          CcPackIcon(
            progress.total > 0 && progress.filled == progress.total
                ? Icons.check_circle_outline_rounded
                : Icons.radio_button_unchecked_rounded,
            color: foreground,
            size: context.respIconSize(baseSize: 20),
          ),
          const CcSpaceSM(),
          Expanded(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Tooltip(
                  message: label,
                  child: Row(
                    children: [
                      Flexible(
                        child: Text(
                          label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: textStyle,
                        ),
                      ),
                      if (hasListening) ...[
                        const CcSpaceSM(),
                        Flexible(
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: CcAssistantPulseDots(
                              colors: [foreground],
                              dotSize: 6,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                const CcSpaceXS(),
                FractionallySizedBox(
                  widthFactor: 0.5,
                  alignment: AlignmentDirectional.centerStart,
                  child: Row(
                    children: [
                      for (var index = 0; index < progress.total; index++) ...[
                        if (index > 0) const CcSpaceXS(),
                        Expanded(
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              borderRadius: context.brSm,
                              color: index < progress.filled
                                  ? foreground
                                  : foreground.withValues(alpha: 0.28),
                            ),
                            child: SizedBox(height: context.respDim(3)),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
          if (statusLabel != null) ...[
            const CcSpaceXS(),
            Text(statusLabel!, style: textStyle),
          ],
          if (statusAction != null)
            SizedBox(
              width: context.respDim(24),
              child: FittedBox(fit: BoxFit.scaleDown, child: statusAction),
            ),
        ],
      ),
    );
  }
}
