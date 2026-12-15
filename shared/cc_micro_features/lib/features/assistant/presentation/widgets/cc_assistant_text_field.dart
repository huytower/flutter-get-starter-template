import 'package:cc_sdk_ui/export_cc_sdk_ui.dart';
import 'package:easy_localization/easy_localization.dart' as el;
import 'package:flutter/material.dart';

import '../../../../l10n/cc_mf_locale_keys.dart';

class CcAssistantTextField extends StatelessWidget {
  const CcAssistantTextField({
    super.key,
    required this.text,
    required this.focus,
    required this.hasEnabled,
    required this.minLines,
    required this.maxLines,
  });
  final TextEditingController text;
  final FocusNode focus;
  final bool hasEnabled;
  final int minLines;
  final int maxLines;

  @override
  Widget build(BuildContext context) {
    final textTheme = context.ccTextTheme;
    final scheme = context.ccColorScheme;
    return TextField(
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
    );
  }
}
