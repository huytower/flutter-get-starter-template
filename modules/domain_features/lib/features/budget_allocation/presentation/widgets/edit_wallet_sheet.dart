import 'package:cc_sdk_ui/export_cc_sdk_ui.dart';
import 'package:domain_features/core/contracts/guideline_provider.dart';
import 'package:domain_features/core/di/di.dart';
import 'package:domain_features/core/domain/entities/wallet_entity.dart';
import 'package:easy_localization/easy_localization.dart' as el;
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:message/export_message.dart';

import '../../../guideline/export_guideline.dart';

/// Bottom sheet for wallet actions (edit/delete).
class EditWalletSheet extends StatelessWidget {
  const EditWalletSheet({
    required this.wallet,
    required this.onEdit,
    required this.onDelete,
    super.key,
  });

  final WalletEntity wallet;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  static Future<void> show(
    BuildContext context, {
    required WalletEntity wallet,
    required VoidCallback onEdit,
    required VoidCallback onDelete,
  }) {
    return CcAdaptiveBottomSheet.show<void>(
      context: context,
      hasScrollControlled: false,
      builder: (_) =>
          EditWalletSheet(wallet: wallet, onEdit: onEdit, onDelete: onDelete),
    );
  }

  @override
  Widget build(BuildContext context) {
    final scheme = context.ccColorScheme;
    return CcSheetCard(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          CcSheetHeader(
            title: wallet.name,
            titleMaxLines: 1,
            icon: Icons.account_balance_wallet_rounded,
            compact: true,
          ),
          Stack(
            clipBehavior: Clip.none,
            children: [
              ListTile(
                leading: CcPackIcon(Icons.edit_outlined, color: scheme.primary),
                title: CcText(el.tr(PrjLocaleKeys.common_edit)),
                onTap: () {
                  Navigator.pop(context);
                  onEdit();
                },
              ),
              if (getIt<GuidelineProvider>().hasAvailable)
                Obx(() {
                  final guideline = getIt<GuidelineProvider>();
                  final showing =
                      guideline.hasTaskActive('wallet_balance') &&
                      wallet.type == WalletType.cash;
                  return Positioned(
                    top: context.respDim(-10),
                    right: context.respDim(-10),
                    child: PrjGuidelineBadge(
                      showing: showing,
                      size: context.respDim(8),
                      label: guideline.bannerDescription,
                      growRight: false,
                    ),
                  );
                }),
            ],
          ),
          ListTile(
            leading: CcPackIcon(Icons.delete_outline, color: scheme.error),
            title: CcText(
              el.tr(PrjLocaleKeys.common_delete),
              textStyle: TextStyle(color: scheme.error),
            ),
            onTap: () {
              Navigator.pop(context);
              onDelete();
            },
          ),
          const CcSpaceSM(),
        ],
      ),
    );
  }
}
