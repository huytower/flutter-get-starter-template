import 'package:auto_route/auto_route.dart';
import 'package:cc_sdk_ui/export_cc_sdk_ui.dart';
import 'package:domain_features/core/presentation/widgets/money_keypad_panel.dart';
import 'package:easy_localization/easy_localization.dart' as el;
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:message/export_message.dart';

import '../../../../core/constant/money_constants.dart';
import '../../../../core/di/di.dart';
import '../../../../core/get_x/prj_get_view.dart';
import '../../../../core/navigation/domain_router.gr.dart';
import '../../../report/presentation/get_x/report_controller.dart';
import '../../../wallet/presentation/widgets/wallet_display_name.dart';
import '../get_x/reconciliation_controller.dart';
import '../widgets/reconciliation_closed_cycle_body.dart';
import '../widgets/reconciliation_description_banner.dart';
import '../widgets/reconciliation_floating_card.dart';
import '../widgets/reconciliation_history_section.dart';
import '../widgets/reconciliation_progress_bar.dart';
import '../widgets/wallet_reconcile_tile.dart';

@RoutePage()
class ReconcilePage extends PrjGetView<ReconciliationController> {
  const ReconcilePage({super.key});

  @override
  PreferredSizeWidget? buildAppBar(BuildContext context) {
    final hasClosedCycle =
        controller.cycle.value?.hasReconciledThisCycle ?? false;
    return CcGradientAppBar.create(
      context,
      leading: CcIconButton.bouncing(
        icon: CcPackIcon(
          Icons.arrow_back_ios_new_rounded,
          color: context.ccColorScheme.onPrimary,
          size: context.respIconSize(baseSize: 24),
        ),
        onTap: () => Navigator.of(context).pop(),
      ),
      title: CcText(
        el.tr(
          hasClosedCycle
              ? PrjLocaleKeys.reconciliation_history
              : PrjLocaleKeys.reconciliation_title,
        ),
        textStyle: context.ccTextTheme.titleMedium?.copyWith(
          color: context.ccColorScheme.onPrimary,
          fontWeight: CcTypographyParams.bold,
        ),
      ),
      // Progress only matters while reconciling; a closed cycle (history
      // view) has nothing left to match. Read inside the base class's Obx, so
      // the bar goes away as soon as the cycle closes.
      actions: hasClosedCycle ? null : const [ReconciliationProgressBar()],
    );
  }

  /// The base retry calls `onInit()`, which only registers listeners for this
  /// controller — reload the data instead.
  @override
  void onRetry(BuildContext context) {
    controller.loadBalances();
    controller.loadHistory();
  }

  /// Mint gradient + finance line art behind the whole body. The dark theme
  /// keeps the plain page background of the other screens.
  @override
  Widget onPageBodyWrapper(BuildContext context, Widget body) {
    if (context.ccColorScheme.brightness == Brightness.dark) return body;
    return Stack(
      children: [
        const Positioned.fill(child: CcFinanceLineArtBackground()),
        body,
      ],
    );
  }

  @override
  Widget? buildContent(BuildContext context) {
    return Obx(() {
      // A closed cycle (reached through "View history", or just confirmed)
      // must not offer another reconciliation.
      if (controller.cycle.value?.hasReconciledThisCycle ?? false) {
        return const ReconciliationClosedCycleBody();
      }
      return Column(
        children: [
          Expanded(child: _buildScrollBody(context)),
          _buildBottomSlot(context),
        ],
      );
    });
  }

  Widget _buildKeypad(BuildContext context) {
    return MoneyKeypadPanel(
      onKeyPress: controller.updateAmount,
      onDelete: controller.deleteChar,
      onClear: controller.clearAmount,
      suggestions: MoneyConstants.getReconciliationQuickAmounts(
        currencyCode: controller.currencyCode,
      ),
      onSuggestion: (value) => controller.setAmount(value),
      onDone: controller.stopEditing,
      activeColor: context.ccColorScheme.primary,
    );
  }

  /// Small tablet and up: the keypad floats over the page instead of pushing
  /// the content up.
  bool _floatingKeypad(BuildContext context) =>
      context.windowSizeClass.hasAtLeast(CcWindowSizeClass.medium);

  /// Bottom room kept free while the floating keypad is up (chips + 4 key rows).
  static const double _floatingKeypadReserve = 280;

  Widget _buildScrollBody(BuildContext context) {
    final base = context.respPadding(CcPaddingParams.PAGE_SM);
    return GestureDetector(
      behavior: HitTestBehavior.translucent,
      onTap: controller.stopEditing,
      child: Obx(() {
        final reserve =
            _floatingKeypad(context) && controller.editingWalletId.value != null
            ? _floatingKeypadReserve
            : 0.0;
        final padding = EdgeInsets.fromLTRB(base, base, base, base + reserve);
        if (CcTwoColumn.shouldUse(context)) {
          return _buildTwoColumnBody(context, padding);
        }
        return ListView(
          padding: padding,
          children: [
            const ReconciliationDescriptionBanner(),
            _buildInstructionText(context),
            _buildWalletTiles(context),
            const ReconciliationHistorySection(),
          ],
        );
      }),
    );
  }

  /// Center the totals beside the first wallet row, then continue with the
  /// remaining wallets and history. Both columns share the same scroll.
  Widget _buildTwoColumnBody(BuildContext context, EdgeInsets padding) {
    final gap = context.respPadding(CcPaddingParams.SPACE_MD);
    return CcMaxWidth(
      maxWidth: CcTwoColumn.defaultMaxWidth,
      child: LayoutBuilder(
        builder: (context, constraints) {
          // Under ~900 dp (an unfolded foldable on its side, a small tablet) the
          // tiles stay one per row and the totals get a wider column, so the
          // card never squeezes its numbers.
          final hasRoom = constraints.maxWidth >= 900;
          final columns = hasRoom ? 2 : 1;
          return ListView(
            padding: padding,
            children: [
              const ReconciliationDescriptionBanner(),
              _buildInstructionText(context),
              Table(
                columnWidths: {
                  0: FlexColumnWidth(hasRoom ? 7 : 6),
                  1: FixedColumnWidth(gap),
                  2: FlexColumnWidth(hasRoom ? 3 : 4),
                },
                defaultVerticalAlignment: TableCellVerticalAlignment.middle,
                children: [
                  TableRow(
                    children: [
                      _buildWalletTiles(
                        context,
                        columns: columns,
                        count: columns,
                      ),
                      const SizedBox.shrink(),
                      Padding(
                        padding: EdgeInsets.only(bottom: gap),
                        child: const ReconciliationFloatingCard(isDocked: true),
                      ),
                    ],
                  ),
                  TableRow(
                    children: [
                      TableCell(
                        verticalAlignment: TableCellVerticalAlignment.top,
                        child: _buildWalletTiles(
                          context,
                          columns: columns,
                          start: columns,
                        ),
                      ),
                      const SizedBox.shrink(),
                      const TableCell(
                        verticalAlignment: TableCellVerticalAlignment.top,
                        child: ReconciliationHistorySection(),
                      ),
                    ],
                  ),
                ],
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildInstructionText(BuildContext context) {
    return CcPadding(
      CcText(
        el.tr(PrjLocaleKeys.reconciliation_instruction),
        textStyle: context.ccTextTheme.labelMedium?.copyWith(
          color: context.ccColorScheme.onSurfaceVariant,
          fontWeight: FontWeight.bold,
        ),
      ),
      CcPaddingParams.SPACE_XS,
      0,
      0,
      CcPaddingParams.SPACE_SM,
    );
  }

  /// The wallet tiles: one per row, or flowing across [columns] columns.
  Widget _buildWalletTiles(
    BuildContext context, {
    int columns = 1,
    int start = 0,
    int? count,
  }) {
    final balances = controller.balances.skip(start);
    final tiles = (count == null ? balances : balances.take(count)).map((
      balance,
    ) {
      return WalletReconcileTile(
        balance: balance,
        onActualChanged: (value) =>
            controller.setActual(balance.wallet.id, value),
        onAcknowledge: () =>
            controller.acknowledgeAdjustment(balance.wallet.id),
        onReview: () => _openWalletReview(
          context,
          balance.wallet.id,
          balance.wallet.displayName(context),
        ),
      );
    }).toList();
    if (columns > 1) return CcMultiColumn(columns: columns, children: tiles);
    return Column(children: tiles);
  }

  /// The money keypad while a wallet amount is being edited, otherwise the
  /// floating totals + confirm card (which also keeps the safe area clear).
  /// On a landscape tablet that card is docked in the right column instead.
  Widget _buildBottomSlot(BuildContext context) {
    return Obx(() {
      if (controller.editingWalletId.value == null) {
        return CcTwoColumn.shouldUse(context)
            ? const SizedBox.shrink()
            : const ReconciliationFloatingCard();
      }

      return SafeArea(
        top: false,
        left: false,
        right: false,
        child: _buildKeypad(context),
      );
    });
  }
}

/// Opens wallet transactions for review, setting the live report filter
/// before navigation so re-entry also refreshes the report.
void _openWalletReview(
  BuildContext context,
  String walletId,
  String walletName,
) {
  final alreadyRegistered = Get.isRegistered<ReportController>();
  final report = alreadyRegistered
      ? Get.find<ReportController>()
      : getIt<ReportController>();

  report.setWalletFilter(walletId, walletName);
  report.requestScrollToDaily();

  if (alreadyRegistered) {
    report.load(showLoading: false);
  } else {
    Get.put(report);
  }

  context.router.push(const ReportRoute());
}
