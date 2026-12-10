import 'package:cc_sdk_ui/export_cc_sdk_ui.dart';
import 'package:flutter/material.dart';

import '../get_x/currency_selection_controller.dart';

/// "Primary currency is X, change it?" line of the currency sheet.
class CurrencyDefaultNotice extends StatelessWidget {
  const CurrencyDefaultNotice({
    required this.controller,
    this.inline = false,
    super.key,
  });

  final CurrencySelectionController controller;
  final bool inline;

  @override
  Widget build(BuildContext context) {
    final scheme = context.ccColorScheme;
    return Padding(
      padding: inline
          ? EdgeInsets.zero
          : EdgeInsets.symmetric(
              horizontal: context.respPadding(CcPaddingParams.PAGE_MD),
              vertical: context.respPadding(CcPaddingParams.SPACE_XS),
            ),
      child: Row(
        mainAxisAlignment: inline
            ? MainAxisAlignment.start
            : MainAxisAlignment.center,
        children: [
          RichText(
            text: TextSpan(
              text:
                  'Primary currency is ${controller.primaryCurrencyCode.value}, ',
              style: context.ccTextTheme.bodySmall?.copyWith(
                color: scheme.onSurface.withValues(alpha: 0.7),
              ),
              children: [
                WidgetSpan(
                  child: GestureDetector(
                    onTap: () => controller.toggleHiddenTags(),
                    child: Text(
                      'change it?',
                      style: context.ccTextTheme.bodySmall?.copyWith(
                        color: scheme.primary,
                        fontWeight: FontWeight.bold,
                        decoration: TextDecoration.underline,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
