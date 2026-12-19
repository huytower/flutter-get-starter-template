import 'package:cc_sdk_ui/export_cc_sdk_ui.dart';
import 'package:easy_localization/easy_localization.dart' as el;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../l10n/cc_mf_locale_keys.dart';

class CcAssistantTextField extends StatelessWidget {
  const CcAssistantTextField({
    super.key,
    required this.text,
    required this.focus,
    required this.hasEnabled,
    this.minLines = 1,
    required this.maxLines,
    this.hasAnimatedSize = false,
  });
  final TextEditingController text;
  final FocusNode focus;
  final bool hasEnabled;
  final int minLines;
  final int maxLines;
  final bool hasAnimatedSize;

  @override
  Widget build(BuildContext context) {
    final textTheme = context.ccTextTheme;
    final scheme = context.ccColorScheme;
    final field = ValueListenableBuilder<TextEditingValue>(
      valueListenable: text,
      builder: (context, value, _) => TextField(
        controller: text,
        focusNode: focus,
        enabled: hasEnabled,
        maxLines: maxLines,
        minLines: minLines,
        maxLength: 1600,
        style: textTheme.bodyMedium?.copyWith(color: scheme.onSurface),
        decoration: InputDecoration(
          isCollapsed: true,
          contentPadding: EdgeInsets.symmetric(
            vertical: context.respPadding(CcPaddingParams.SPACE_MD),
          ),
          counterText: '',
          suffixIcon: value.text.isEmpty ? null : _actions(context, value.text),
          suffixIconConstraints: const BoxConstraints(
            minHeight: kMinInteractiveDimension,
          ),
          border: InputBorder.none,
          enabledBorder: InputBorder.none,
          focusedBorder: InputBorder.none,
          disabledBorder: InputBorder.none,
          errorBorder: InputBorder.none,
          focusedErrorBorder: InputBorder.none,
          hintText: el.tr(CcMfLocaleKeys.assistant_input),
          hintStyle: textTheme.bodyMedium?.copyWith(
            color: scheme.onSurfaceVariant,
          ),
        ),
      ),
    );
    if (!hasAnimatedSize || MediaQuery.disableAnimationsOf(context))
      return field;
    return AnimatedSize(
      duration: const Duration(milliseconds: 200),
      curve: Curves.easeInOutCubic,
      alignment: Alignment.bottomCenter,
      child: field,
    );
  }

  Widget _actions(BuildContext context, String value) => Semantics(
    container: true,
    explicitChildNodes: true,
    child: IgnorePointer(
      ignoring: !hasEnabled,
      child: Opacity(
        opacity: hasEnabled ? 1 : 0.45,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            CcIconButton.bouncing(
              onTap: text.clear,
              useDebounce: false,
              tooltip: el.tr(CcMfLocaleKeys.assistant_clear),
              width: kMinInteractiveDimension - 15,
              height: kMinInteractiveDimension,
              icon: CcPackIcon(
                Icons.close_rounded,
                size: context.respIconSize(baseSize: 18),
                color: context.ccColorScheme.onSurfaceVariant,
              ),
            ),
            Tooltip(
              message: el.tr(CcMfLocaleKeys.assistant_copy),
              child: CcCopyButton(
                onTap: () => Clipboard.setData(ClipboardData(text: value)),
                width: kMinInteractiveDimension - 15     ,
                height: kMinInteractiveDimension,
                baseIconSize: 18,
                iconColor: context.ccColorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    ),
  );
}
