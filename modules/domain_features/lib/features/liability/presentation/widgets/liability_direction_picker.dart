import 'package:cc_sdk_ui/export_cc_sdk_ui.dart';
import 'package:domain_features/core/domain/entities/liability_entity.dart';
import 'package:easy_localization/easy_localization.dart' as el;
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:message/export_message.dart';

/// Two buttons that pick whether a liability is borrowed or lent. [value]
/// holds a [LiabilityDirection] value.
class LiabilityDirectionPicker extends StatelessWidget {
  const LiabilityDirectionPicker({
    super.key,
    required this.value,
    required this.onChanged,
  });

  final RxString value;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Obx(
            () => _buildButton(
              context,
              LiabilityDirection.borrow,
              el.tr(PrjLocaleKeys.transaction_liability_direction_borrow),
              Icons.waving_hand,
            ),
          ),
        ),
        const CcSpaceSM(),
        Expanded(
          child: Obx(
            () => _buildButton(
              context,
              LiabilityDirection.lend,
              el.tr(PrjLocaleKeys.transaction_liability_direction_lend),
              Icons.handshake_outlined,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildButton(
    BuildContext context,
    String direction,
    String label,
    IconData icon,
  ) {
    final hasSelected = value.value == direction;
    final scheme = context.ccColorScheme;

    return CcBouncing(
      onTap: () => onChanged(direction),
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: EdgeInsets.symmetric(
          vertical: context.respPadding(CcPaddingParams.SPACE_MD),
        ),
        decoration: BoxDecoration(
          color: hasSelected
              ? scheme.primaryContainer.withValues(alpha: 0.2)
              : scheme.onSurface.withValues(alpha: 0.04),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: hasSelected
                ? scheme.primary.withValues(alpha: 0.3)
                : scheme.onSurface.withValues(alpha: 0.08),
            width: hasSelected ? 2 : 1,
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              size: context.respIconSize(baseSize: 18),
              color: hasSelected ? scheme.primary : scheme.onSurfaceVariant,
            ),
            const CcSpaceSM(),
            CcText(
              label,
              textStyle: context.ccTextTheme.labelMedium?.copyWith(
                fontWeight: hasSelected
                    ? CcTypographyParams.bold
                    : FontWeight.normal,
                color: hasSelected ? scheme.primary : scheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
