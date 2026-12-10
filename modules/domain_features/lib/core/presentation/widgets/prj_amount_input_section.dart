import 'package:cc_sdk_ui/export_cc_sdk_ui.dart';
import 'package:domain_features/core/constant/currency_constants.dart';
import 'package:domain_features/core/currency/money_formatter.dart';
import 'package:domain_features/core/presentation/helper/quick_amount_values.dart';
import 'package:easy_localization/easy_localization.dart' as el;
import 'package:flutter/material.dart';
import 'package:message/export_message.dart';
import 'package:theme/export_theme.dart';

/// A specialized input section for transaction amounts, featuring a display box
/// with a label prefix, formatted amount, action buttons, and quick-amount chips.
class PrjAmountInputSection extends StatelessWidget {
  final String label;
  final String amountStr;
  final List<int> quickAmounts;

  /// Slimmer box with a smaller amount, for a field inside a list item.
  final bool compact;

  /// Shows the quick-amount chips under the box.
  final bool hasQuickChips;

  /// Leaves the amount blank (only the label shows) until a value is set.
  final bool isEmpty;
  final bool hasKeypadVisible;
  final Color? activeColor;
  final String currencyCode;
  final VoidCallback onTap;
  final Function(int) onQuickAmountSelected;
  final VoidCallback? onClear;
  final VoidCallback? onCopy;
  final GlobalKey? fieldKey;

  const PrjAmountInputSection({
    super.key,
    required this.label,
    required this.amountStr,
    this.quickAmounts = const [],
    this.compact = false,
    this.hasQuickChips = true,
    this.isEmpty = false,
    required this.hasKeypadVisible,
    required this.onTap,
    this.onQuickAmountSelected = _ignoreQuickAmount,
    this.currencyCode = CurrencyConstants.defaultCurrencyCode,
    this.activeColor,
    this.onClear,
    this.onCopy,
    this.fieldKey,
  });

  Color _getAccent(BuildContext context) =>
      activeColor ?? context.ccColorScheme.error;

  String get _limitedAmountStr =>
      amountStr.length > 11 ? amountStr.substring(0, 11) : amountStr;

  @override
  Widget build(BuildContext context) {
    final accent = _getAccent(context);

    if (!hasQuickChips) return _buildInputBox(context, accent);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildInputBox(context, accent),
        const CcSpaceSM(),
        _buildQuickChips(context, accent),
      ],
    );
  }

  static void _ignoreQuickAmount(int _) {}

  Widget _buildInputBox(BuildContext context, Color accent) {
    return CcBouncing(
      key: fieldKey,
      onTap: onTap,
      borderRadius: context.brMd,
      child: Container(
        padding: EdgeInsets.symmetric(
          horizontal: context.respPadding(CcPaddingParams.SPACE_SM),
          vertical: context.respPadding(CcPaddingParams.SPACE_XS),
        ),
        height: context.respDim(compact ? 36 : 45),
        decoration: BoxDecoration(
          color: context.ccColorScheme.surfaceVariant.withAlpha(80),
          borderRadius: context.brMd,
          border: hasKeypadVisible
              ? Border.all(color: accent, width: 1)
              : context.borderTextField,
        ),
        child: compact
            ? _buildCompactRow(context, accent)
            : Stack(
                children: [
                  _buildLabelPrefix(context),
                  _buildCenteredAmount(context, accent),
                  _buildActionButtons(context),
                ],
              ),
      ),
    );
  }

  /// Compact box: the amount sits between the label and the buttons instead
  /// of being centered over them, so a narrow list item never overlaps them.
  Widget _buildCompactRow(BuildContext context, Color accent) {
    return Row(
      children: [
        _buildLabelPrefix(context),
        const CcSpaceSM(),
        Expanded(
          child: FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerRight,
            child: _buildFormattedAmount(context, accent),
          ),
        ),
        _buildActionButtons(context),
      ],
    );
  }

  /// Pop's wider, heavier digits would run into the label and the buttons in
  /// a narrow box, so they scale down between them.
  Widget _buildCenteredAmount(BuildContext context, Color accent) {
    final amount = _buildFormattedAmount(context, accent);
    if (!context.hasPopStyle) return amount;
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: context.respDim(48)),
      child: Center(
        child: FittedBox(fit: BoxFit.scaleDown, child: amount),
      ),
    );
  }

  Widget _buildLabelPrefix(BuildContext context) {
    return Align(
      alignment: Alignment.centerLeft,
      child: CcText(
        label,
        textStyle: context.ccTextTheme.labelSmall?.copyWith(
          fontWeight: context.popWeight(FontWeight.w600),
          color: context.ccColorScheme.onSurfaceVariant.withAlpha(70),
        ),
      ),
    );
  }

  Widget _buildFormattedAmount(BuildContext context, Color accent) {
    if (isEmpty) return const SizedBox.shrink();
    return Align(
      alignment: Alignment.center,
      child: CcText(
        MoneyFormatter.formatWithSymbol(
          int.tryParse(_limitedAmountStr) ?? 0,
          currencyCode: currencyCode,
        ),
        align: Alignment.center,
        textAlign: TextAlign.center,
        textStyle:
            (compact
                    ? context.ccTextTheme.titleSmall
                    : context.ccTextTheme.headlineMedium)
                ?.copyWith(
                  fontWeight:
                      context.popWeight(FontWeight.w800) ??
                      CcTypographyParams.bold,
                  letterSpacing: context.hasPopStyle ? -0.5 : null,
                  color: accent,
                ),
      ),
    );
  }

  Widget _buildActionButtons(BuildContext context) {
    return Align(
      alignment: Alignment.centerRight,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          if (onCopy != null)
            CcIconButton.bouncing(
              width: context.respDim(20),
              height: context.respDim(20),
              icon: CcPackIcon(
                Icons.copy_rounded,
                color: context.ccColorScheme.onSurfaceVariant.withAlpha(80),
                size: context.respIconSize(baseSize: 14),
              ),
              onTap: onCopy!,
              tooltip: el.tr(PrjLocaleKeys.common_copy),
            ),
          if (onClear != null)
            CcIconButton.bouncing(
              width: context.respDim(20),
              height: context.respDim(20),
              icon: CcPackIcon(
                Icons.close_rounded,
                color: context.ccColorScheme.onSurfaceVariant.withAlpha(80),
                size: context.respIconSize(baseSize: 14),
              ),
              onTap: onClear!,
              tooltip: el.tr(PrjLocaleKeys.common_clear),
            ),
        ],
      ),
    );
  }

  Widget _buildQuickChips(BuildContext context, Color accent) {
    return CcQuickValueChips<int>(
      labelWeight: context.popWeight(FontWeight.w700),
      items: QuickAmountValues.from(quickAmounts, currencyCode: currencyCode),
      onSelected: onQuickAmountSelected,
      activeColor: accent,
    );
  }
}
