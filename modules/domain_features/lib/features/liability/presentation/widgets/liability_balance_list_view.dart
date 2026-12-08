import 'package:cc_sdk/export_cc_sdk.dart';
import 'package:cc_sdk_ui/export_cc_sdk_ui.dart';
import 'package:domain_features/core/domain/entities/liability_entity.dart';
import 'package:easy_localization/easy_localization.dart' as el;
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:message/export_message.dart';

import '../../../../core/get_x/prj_get_view.dart';
import '../../../../core/presentation/helper/transaction_form_helpers.dart';
import '../../../../core/presentation/widgets/ticket/seam_ticket_section.dart';
import '../../domain/entities/liability_balance_entity.dart';
import '../get_x/liability_list_controller.dart';
import 'add_liability_sheet.dart';
import 'liability_balance_card.dart';
import 'liability_delete_sheet.dart';

/// The page shared by the borrow and the lend lists: a hero with the total, a
/// title ticket over the seam under it, and the cards in one, two or three
/// columns by the width the page is given.
///
/// [LiabilityGridPage] and [LendListPage] only pick the [direction].
class LiabilityBalanceListView extends StatefulWidget {
  const LiabilityBalanceListView({
    super.key,
    required this.direction,
    this.openAddOnStart = false,
  });

  /// A [LiabilityDirection] value.
  final String direction;

  /// Opens the "add" sheet as soon as the page is shown.
  final bool openAddOnStart;

  @override
  State<LiabilityBalanceListView> createState() =>
      _LiabilityBalanceListViewState();
}

class _LiabilityBalanceListViewState extends State<LiabilityBalanceListView> {
  late final LiabilityListController controller;

  @override
  void initState() {
    super.initState();
    if (!Get.isRegistered<LiabilityListController>()) {
      Get.put(getIt<LiabilityListController>(), permanent: true);
    }
    controller = Get.find<LiabilityListController>();
    // Ensure edit mode is always off when entering the page.
    controller.hasEditMode.value = false;

    if (widget.openAddOnStart) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _openAddSheet(context, controller, widget.direction);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return _LiabilityBalanceListBody(
      controller: controller,
      direction: widget.direction,
    );
  }
}

class _LiabilityBalanceListBody extends PrjGetView<LiabilityListController> {
  const _LiabilityBalanceListBody({
    required this.controller,
    required this.direction,
  });

  @override
  final LiabilityListController controller;
  final String direction;

  bool get _isLend => direction == LiabilityDirection.lend;

  @override
  PreferredSizeWidget buildAppBar(BuildContext context) {
    final onPrimary = context.ccColorScheme.onPrimary;

    return CcGradientAppBar.create(
      context,
      leading: Obx(
        () => CcIconButton.bouncing(
          icon: CcPackIcon(
            controller.hasEditMode.value
                ? Icons.close_rounded
                : Icons.arrow_back_ios_new_rounded,
            color: onPrimary,
            size: context.respIconSize(baseSize: 24),
          ),
          onTap: () => controller.onCloseEditMode(context),
        ),
      ),
      title: CcText(
        el.tr(
          _isLend
              ? PrjLocaleKeys.liability_lend
              : PrjLocaleKeys.liability_list_title,
        ),
        textStyle: context.ccTextTheme.titleLarge?.copyWith(
          color: onPrimary,
          fontWeight: CcTypographyParams.bold,
        ),
      ),
      actions: [
        CcIconButton.bouncing(
          icon: CcPackIcon(
            Icons.add_circle_outline_rounded,
            color: onPrimary,
            size: context.respIconSize(baseSize: 24),
          ),
          onTap: () => _openAddSheet(context, controller, direction),
        ),
        Obx(() {
          return CcIconButton.bouncing(
            onTap: controller.toggleEditMode,
            tooltip: controller.hasEditMode.value
                ? el.tr(PrjLocaleKeys.common_done)
                : el.tr(PrjLocaleKeys.common_edit),
            icon: AnimatedSwitcher(
              duration: const Duration(milliseconds: 200),
              child: CcPackIcon(
                controller.hasEditMode.value
                    ? Icons.check_circle_outline_rounded
                    : Icons.tune_rounded,
                key: ValueKey(controller.hasEditMode.value),
                color: onPrimary,
                size: context.respIconSize(baseSize: 24),
              ),
            ),
          );
        }),
        const CcSpaceSM(),
      ],
    );
  }

  @override
  Widget buildContent(BuildContext context) {
    return Obx(() {
      final balances = _isLend
          ? controller.lendBalances
          : controller.borrowBalances;
      final hasEdit = controller.hasEditMode.value;

      return PopScope(
        canPop: !hasEdit,
        onPopInvokedWithResult: (didPop, result) {
          if (didPop || hasEdit) controller.hasEditMode.value = false;
        },
        child: SingleChildScrollView(
          padding: EdgeInsets.only(bottom: context.respDim(100)),
          child: SeamTicketSection(
            hero: const SizedBox(),
            title: el.tr(
              _isLend
                  ? PrjLocaleKeys.liability_lend
                  : PrjLocaleKeys.liability_list_title,
            ),
            actions: const SizedBox.shrink(),
            // The ticket covers the top of the cards: keep it off them.
            body: Padding(
              padding: EdgeInsets.only(top: context.respDim(16)),
              child: balances.isEmpty
                  ? _buildEmpty(context)
                  : _buildCards(context, balances, hasEdit),
            ),
          ),
        ),
      );
    });
  }

  String _formatTotal(List<LiabilityBalanceEntity> balances) {
    if (!controller.hasBalanceVisible) return '*********';
    final total = balances.fold<int>(0, (sum, b) => sum + b.remainingToShow);
    return TransactionFormHelpers.formatShortWithSymbol(
      total,
      currencyCode: controller.currencyCode,
    );
  }

  Widget _buildEmpty(BuildContext context) {
    return Padding(
      padding: EdgeInsets.all(context.respPadding(CcPaddingParams.PAGE_SM)),
      child: CcText(
        el.tr(PrjLocaleKeys.liability_empty_state_v2),
        align: Alignment.center,
        textAlign: TextAlign.center,
        textStyle: context.ccTextTheme.bodyMedium?.copyWith(
          color: context.ccColorScheme.onSurfaceVariant,
        ),
      ),
    );
  }

  /// One column on a compact window, two on a medium one, three from expanded
  /// up, measured from the width the list is given.
  Widget _buildCards(
    BuildContext context,
    List<LiabilityBalanceEntity> balances,
    bool hasEdit,
  ) {
    final gap = context.respPadding(CcPaddingParams.SPACE_MD);

    return LayoutBuilder(
      builder: (context, constraints) {
        final sizeClass = CcWindowSizeClass.fromWidth(constraints.maxWidth);
        final columns = sizeClass.hasAtLeast(CcWindowSizeClass.expanded)
            ? 3
            : sizeClass.hasAtLeast(CcWindowSizeClass.medium)
            ? 2
            : 1;

        return Padding(
          padding: EdgeInsets.symmetric(
            horizontal: context.respPadding(CcPaddingParams.PAGE_SM),
          ),
          child: CcMaxWidth(
            maxWidth: CcTwoColumn.defaultMaxWidth,
            child: CcMultiColumn(
              columns: columns,
              columnGap: gap,
              rowGap: gap,
              children: [
                for (final balance in balances)
                  LiabilityBalanceCard(
                    key: ValueKey(balance.liability.id),
                    balance: balance,
                    direction: direction,
                    hasEditMode: hasEdit,
                    onEdit: () => _openAddSheet(
                      context,
                      controller,
                      direction,
                      editing: balance.liability,
                    ),
                    onDelete: () =>
                        _confirmDelete(context, balance.liability.id),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }

  Future<void> _confirmDelete(BuildContext context, String id) async {
    final confirmed = await LiabilityDeleteSheet.show(context);
    if (!confirmed || !context.mounted) return;
    await controller.deleteLiability(context, id);
  }
}

/// Opens the sheet that adds a liability, or, with [editing], the one that
/// changes that liability's type and icon.
Future<void> _openAddSheet(
  BuildContext context,
  LiabilityListController controller,
  String direction, {
  LiabilityEntity? editing,
}) async {
  final created = await AddLiabilitySheet.show(
    context,
    initialDirection: direction,
    showDirectionToggle: false,
    editing: editing,
  );
  if (created == true) controller.load();
}
