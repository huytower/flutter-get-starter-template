import 'package:cc_sdk_ui/export_cc_sdk_ui.dart';
import 'package:easy_localization/easy_localization.dart' as el;
import 'package:flutter/material.dart';
import 'package:message/export_message.dart';

/// Why the emergency fund cannot be added yet, with the guide that unlocks it.
class EmergencyFundLockedHint extends StatelessWidget {
  const EmergencyFundLockedHint({super.key, required this.onViewEbook});

  final VoidCallback onViewEbook;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: context.respPadding(12),
        vertical: context.respPadding(10),
      ),
      decoration: BoxDecoration(
        color: context.ccColorScheme.onSurface.withAlpha(10),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            Icons.lock_outline_rounded,
            size: context.respIconSize(baseSize: 18),
            color: context.ccColorScheme.primary,
          ),
          const CcSpaceXS(),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                CcText(
                  el.tr(PrjLocaleKeys.wallet_emergency_fund_locked_hint),
                  textStyle: context.ccTextTheme.bodySmall,
                ),
                const CcSpaceXS(),
                CcBouncing(
                  onTap: onViewEbook,
                  child: CcText(
                    el.tr(PrjLocaleKeys.wallet_emergency_fund_view_ebook),
                    textStyle: context.ccTextTheme.bodySmall?.copyWith(
                      color: context.ccColorScheme.primary,
                      fontWeight: CcTypographyParams.bold,
                      decoration: TextDecoration.underline,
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
