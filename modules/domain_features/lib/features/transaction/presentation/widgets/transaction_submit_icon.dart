import 'package:cc_sdk_ui/export_cc_sdk_ui.dart';
import 'package:flutter/material.dart';
import 'package:theme/export_theme.dart';

/// The arrow on a submit button, drawn like the one in the page header: the
/// Pop style's coloured ball in the form's accent, a plain glyph otherwise.
///
/// ```dart
/// CcSubmitButton(leading: TransactionSubmitIcon(isIncome: true, accentColor: c), ...)
/// ```
class TransactionSubmitIcon extends StatelessWidget {
  const TransactionSubmitIcon({
    super.key,
    required this.isIncome,
    required this.accentColor,
    this.baseSize = 28,
  });

  /// Arrow up for money in, arrow down for money out.
  final bool isIncome;
  final Color accentColor;
  final double baseSize;

  @override
  Widget build(BuildContext context) {
    final size = context.respIconSize(baseSize: baseSize);
    return PrjStyleIcon(
      popIcon: isIncome ? PrjPopIcons.arrowUp : PrjPopIcons.arrowDown,
      popSize: size,
      accentColor: accentColor,
      child: CcPackIcon(
        isIncome ? Icons.arrow_circle_up : Icons.arrow_circle_down,
        size: size,
        color: Theme.of(context).colorScheme.onPrimary,
      ),
    );
  }
}
