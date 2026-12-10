import 'package:cc_bridge/export_cc_bridge.dart' hide getIt;
import 'package:easy_localization/easy_localization.dart' as el;
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:message/export_message.dart';

import '../../../firestore/financial_data_sync_service.dart';

class ProfileSyncStatusIcon extends StatelessWidget {
  const ProfileSyncStatusIcon({super.key, required this.syncService});

  final FinancialDataSyncService syncService;

  /// Sync indicator, resolved in strict priority order.
  ///
  /// Syncing is checked before pending on purpose: mid-merge the user is
  /// actively being rescued, and showing "N items not backed up — tap to
  /// sync" while the sync is already running invites a redundant tap.
  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final service = syncService;
      final online = service.hasOnline.value;
      final syncing = service.hasSyncing.value;
      final pending = service.pendingCount.value;

      final iconColor = context.ccColorScheme.onPrimary.withOpacity(0.8);
      final iconSize = context.respIconSize(baseSize: 20);

      late final Widget indicator;
      late final String tooltip;
      late final bool flagged;
      late final bool tappable;

      if (!online) {
        indicator = CcPackIcon(
          Icons.cloud_off_rounded,
          size: iconSize,
          color: iconColor,
        );
        tooltip = el.tr(PrjLocaleKeys.sync_offline_tooltip);
        flagged = true;
        tappable = false;
      } else if (syncing) {
        indicator = SizedBox(
          width: iconSize,
          height: iconSize,
          child: CircularProgressIndicator(
            strokeWidth: context.respDim(2),
            valueColor: AlwaysStoppedAnimation<Color>(iconColor),
          ),
        );
        tooltip = el.tr(PrjLocaleKeys.sync_syncing_tooltip);
        // Not an error and not actionable while the sync is in flight.
        flagged = false;
        tappable = false;
      } else if (pending > 0) {
        indicator = CcPackIcon(
          Icons.cloud_sync_rounded,
          size: iconSize,
          color: iconColor,
        );
        tooltip = el.tr(
          PrjLocaleKeys.sync_pending_tooltip,
          namedArgs: {'count': '$pending'},
        );
        flagged = true;
        tappable = true;
      } else {
        indicator = CcPackIcon(
          Icons.cloud_done_rounded,
          size: iconSize,
          color: iconColor,
        );
        tooltip = el.tr(PrjLocaleKeys.sync_synced_tooltip);
        flagged = false;
        tappable = false;
      }

      return CcIconButton(
        // The base constructor (not `.bouncing`) because that factory demands
        // a non-null callback. A null `onTap` is what makes the non-actionable
        // states genuinely inert. `isEnable` is deliberately left at its
        // default: it dims to 50% opacity, which would under-emphasise the
        // healthy "synced" icon — the red badge already carries "needs
        // attention" and the spinner already carries "busy".
        onTap: tappable ? () => service.syncAll() : null,
        icon: Stack(
          clipBehavior: Clip.none,
          children: [
            indicator,
            if (flagged)
              Positioned(
                right: context.respDim(-2),
                top: context.respDim(-2),
                child: Container(
                  width: context.respDim(8),
                  height: context.respDim(8),
                  decoration: BoxDecoration(
                    color: context.ccColorScheme.error,
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: context.ccColorScheme.surface,
                      width: context.respDim(1),
                    ),
                  ),
                ),
              ),
          ],
        ),
        tooltip: tooltip,
      );
    });
  }
}
