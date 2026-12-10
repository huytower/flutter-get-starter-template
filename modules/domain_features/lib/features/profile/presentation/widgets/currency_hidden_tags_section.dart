import 'package:cc_sdk_ui/export_cc_sdk_ui.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../../core/constant/currency_constants.dart';
import '../../../../core/currency/money_formatter.dart';
import '../get_x/currency_selection_controller.dart';

/// The row of other currencies the user can pick as primary, shown after
/// tapping "change it?".
class CurrencyHiddenTagsSection extends StatelessWidget {
  const CurrencyHiddenTagsSection({required this.controller, super.key});

  final CurrencySelectionController controller;

  @override
  Widget build(BuildContext context) {
    final scheme = context.ccColorScheme;
    return Obx(() {
      if (!controller.showHiddenTags.value) return const SizedBox.shrink();

      final currencies = CurrencyConstants.supportedCurrencyCodes
          .where(
            (code) =>
                code.toUpperCase() !=
                controller.primaryCurrencyCode.value.toUpperCase(),
          )
          .toList();
      return Padding(
        padding: EdgeInsets.fromLTRB(
          context.respPadding(CcPaddingParams.PAGE_MD),
          0,
          context.respPadding(CcPaddingParams.PAGE_MD),
          context.respPadding(CcPaddingParams.SPACE_XS),
        ),
        child: Wrap(
          spacing: context.respDim(8),
          runSpacing: context.respDim(8),
          children: currencies.map((code) {
            final hasSelected =
                code.toUpperCase() ==
                controller.primaryCurrencyCode.value.toUpperCase();
            final symbol = MoneyFormatter.getSymbol(code);
            return InkWell(
              onTap: () {
                controller.setPrimaryCurrency(code);
              },
              borderRadius: context.brMd,
              child: Container(
                padding: EdgeInsets.symmetric(
                  horizontal: context.respDim(10),
                  vertical: context.respDim(6),
                ),
                decoration: BoxDecoration(
                  color: Colors.transparent,
                  border: Border.all(
                    color: hasSelected
                        ? scheme.primary
                        : scheme.outline.withValues(alpha: 0.3),
                    width: hasSelected ? 1.5 : 1,
                  ),
                  borderRadius: context.brMd,
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    SizedBox(
                      width: 18,
                      height: 18,
                      child: CcPackCheckbox(
                        value: hasSelected,
                        onChanged: (_) {
                          controller.setPrimaryCurrency(code);
                        },
                        activeColor: scheme.primary,
                        materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      ),
                    ),
                    const SizedBox(width: 6),
                    CcText(
                      symbol,
                      textStyle: context.ccTextTheme.bodySmall?.copyWith(
                        fontWeight: FontWeight.bold,
                        color: hasSelected ? scheme.primary : scheme.onSurface,
                      ),
                    ),
                    const SizedBox(width: 4),
                    CcText(
                      code,
                      textStyle: context.ccTextTheme.bodySmall?.copyWith(
                        fontWeight: hasSelected
                            ? FontWeight.bold
                            : FontWeight.normal,
                        color: hasSelected ? scheme.primary : scheme.onSurface,
                      ),
                    ),
                  ],
                ),
              ),
            );
          }).toList(),
        ),
      );
    });
  }
}
