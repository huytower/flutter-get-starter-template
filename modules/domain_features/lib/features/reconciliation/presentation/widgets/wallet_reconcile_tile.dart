import 'package:cc_sdk_ui/export_cc_sdk_ui.dart';
import 'package:easy_localization/easy_localization.dart' as el;
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:message/export_message.dart';
import 'package:theme/export_theme.dart';

import '../../../../core/currency/money_formatter.dart';
import '../../../../core/di/di.dart';
import '../../../../features/wallet/presentation/helper/wallet_pop_icons.dart';
import '../../../wallet/domain/entities/wallet_balance_entity.dart';
import '../../../wallet/presentation/get_x/wallet_controller.dart';
import '../../../wallet/presentation/widgets/wallet_display_name.dart';
import '../get_x/reconciliation_controller.dart';
import 'wallet_actual_balance_input.dart';
import 'wallet_reconcile_status_chip.dart';
import 'wallet_reconcile_status_row.dart';

/// One wallet being reconciled. The header row mirrors the Wallet list card
/// (icon, name, balance) so both pages read the same; under it the counted
/// amount and the wallet's status.
class WalletReconcileTile extends StatelessWidget {
  final WalletBalanceEntity balance;
  final ValueChanged<int> onActualChanged;
  final VoidCallback onAcknowledge;
  final VoidCallback onReview;

  const WalletReconcileTile({
    super.key,
    required this.balance,
    required this.onActualChanged,
    required this.onAcknowledge,
    required this.onReview,
  });

  @override
  Widget build(BuildContext context) {
    final controller = Get.find<ReconciliationController>();
    final walletController = Get.isRegistered<WalletController>()
        ? Get.find<WalletController>()
        : Get.put(getIt<WalletController>());

    final stacked = CcTwoColumn.shouldUse(context);

    return Obx(() {
      final currencyCode = walletController.currencyCode.value;
      final counted = controller.actualOf(balance.wallet.id);
      final hasCounted = counted != null;
      final actual = counted ?? balance.bookBalance;
      final diff = actual - balance.bookBalance;
      final hasBalanced = diff == 0;
      final hasAcknowledged = controller.hasAcknowledged(balance.wallet.id);
      final hasResolved = hasBalanced || hasAcknowledged;
      final hasEditing = controller.editingWalletId.value == balance.wallet.id;
      final scheme = context.ccColorScheme;
      final hasMismatch = hasCounted && !hasResolved;
      final toneColor = hasMismatch ? scheme.error : scheme.primary;

      final statusChip = WalletReconcileStatusChip(
        hasCounted: hasCounted,
        hasBalanced: hasBalanced,
        hasAcknowledged: hasAcknowledged,
        diff: diff,
        currencyCode: currencyCode,
      );
      // Off by an amount (or the narrow two-column tile): the chip moves to its
      // own row, next to the wallet's actions.
      final hasStatusRow = stacked || (hasCounted && !hasBalanced);

      // Keeps the tile above the money keypad while its amount is edited.
      return CcScrollIntoView(
        hasActive: hasEditing,
        child: Container(
          margin: EdgeInsets.only(
            bottom: context.respDim(CcPaddingParams.SPACE_MD),
          ),
          padding: EdgeInsets.all(
            context.respPadding(CcPaddingParams.SPACE_MD),
          ),
          decoration: BoxDecoration(
            color: Color.alphaBlend(
              toneColor.withValues(alpha: hasMismatch ? 0.06 : 0.05),
              scheme.surface,
            ),
            borderRadius: context.brLg,
            border: hasEditing
                ? context.borderStrong
                : hasMismatch
                ? Border.all(
                    color: scheme.error.withValues(alpha: 0.4),
                    width: context.borderSubtle.top.width,
                  )
                : context.borderSubtle,
            boxShadow: context.softShadow,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _buildHeader(context, scheme, currencyCode, toneColor),
              const CcSpaceSM(),
              Row(
                children: [
                  Expanded(
                    child: WalletActualBalanceInput(
                      actual: counted,
                      hasEditing: hasEditing,
                      currencyCode: currencyCode,
                      onTap: () => controller.startEditing(balance.wallet.id),
                      onClear: () {
                        if (hasEditing) {
                          controller.clearAmount();
                        } else {
                          controller.resetActual(balance.wallet.id);
                        }
                      },
                    ),
                  ),
                  if (!hasStatusRow) ...[const CcSpaceSM(), statusChip],
                ],
              ),
              if (hasStatusRow) ...[
                const CcSpaceSM(),
                WalletReconcileStatusRow(
                  hasCounted: hasCounted,
                  hasBalanced: hasBalanced,
                  hasAcknowledged: hasAcknowledged,
                  diff: diff,
                  currencyCode: currencyCode,
                  onAcknowledge: onAcknowledge,
                  onReview: onReview,
                ),
              ],
            ],
          ),
        ),
      );
    });
  }

  /// `[icon] [wallet name] [Book / amount]` — same order as the Wallet list.
  Widget _buildHeader(
    BuildContext context,
    ColorScheme scheme,
    String currencyCode,
    Color toneColor,
  ) {
    return Row(
      children: [
        Container(
          padding: EdgeInsets.all(context.respDim(6)),
          decoration: BoxDecoration(
            color: toneColor.withValues(alpha: 0.12),
            shape: BoxShape.circle,
          ),
          child: PrjStyleIcon(
            popIcon: WalletPopIcons.of(balance.wallet.type),
            popSize: context.respDim(26),
            child: CcIconToken(
              iconDataFromCode(balance.wallet.iconCode),
              size: 22,
            ),
          ),
        ),
        SizedBox(width: context.respPadding(CcPaddingParams.SPACE_SM)),
        Expanded(
          flex: 3,
          child: CcText(
            balance.wallet.displayName(context),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            align: Alignment.centerLeft,
            textAlign: TextAlign.start,
            textStyle: context.ccTextTheme.titleSmall?.copyWith(
              fontWeight: CcTypographyParams.bold,
            ),
          ),
        ),
        const CcSpaceSM(),
        Flexible(
          flex: 2,
          child: Align(
            alignment: Alignment.centerRight,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerRight,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  CcText(
                    el.tr(PrjLocaleKeys.reconciliation_book),
                    textStyle: context.ccTextTheme.labelSmall?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerRight,
                    child: CcText(
                      formatCurrencyWithSymbol(
                        balance.bookBalance,
                        currencyCode: currencyCode,
                      ),
                      maxLines: 1,
                      textStyle: context.ccTextTheme.titleSmall?.copyWith(
                        fontWeight: CcTypographyParams.bold,
                        color: balance.bookBalance >= 0
                            ? scheme.onSurface
                            : scheme.error,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}
