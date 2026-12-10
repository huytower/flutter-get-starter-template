import 'package:cc_sdk_ui/export_cc_sdk_ui.dart';
import 'package:flutter/material.dart';

/// Credits the exchange-rate provider at the bottom of the currency sheet.
class CurrencyProviderAttribution extends StatelessWidget {
  const CurrencyProviderAttribution({this.inline = false, super.key});

  final bool inline;

  @override
  Widget build(BuildContext context) {
    final scheme = context.ccColorScheme;
    return CcText(
      'Exchange rates provided by Frankfurter service',
      align: inline ? Alignment.centerLeft : Alignment.center,
      textAlign: inline ? TextAlign.start : TextAlign.center,
      textStyle: context.ccTextTheme.labelSmall?.copyWith(
        color: scheme.onSurface.withValues(alpha: 0.5),
      ),
    );
  }
}
