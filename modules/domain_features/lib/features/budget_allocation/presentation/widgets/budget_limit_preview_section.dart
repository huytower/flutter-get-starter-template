import 'package:auto_route/auto_route.dart';
import 'package:cc_sdk_ui/export_cc_sdk_ui.dart';
import 'package:domain_features/core/contracts/guideline_provider.dart';
import 'package:easy_localization/easy_localization.dart' as el;
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:message/export_message.dart';

import '../../../../core/di/di.dart';
import '../../../../core/navigation/domain_router.gr.dart';
import '../../../../core/presentation/widgets/ticket/seam_ticket_section.dart';
import '../../../budget_limit/domain/usecases/sort_budget_limits_by_progress_usecase.dart';
import '../../../budget_limit/export_budget_limit.dart';
import '../../../guideline/export_guideline.dart';

/// The budget limits of the month: a two-column grid whose title ticket lies
/// over the gap between its first and second rows ([SeamTicketSection]).
class BudgetLimitPreviewSection extends StatelessWidget {
  const BudgetLimitPreviewSection({super.key});

  static const int _columns = 2;

  @override
  Widget build(BuildContext context) {
    final guideline = getIt<GuidelineProvider>();

    return Obx(() {
      final budgets = getIt<SortBudgetLimitsByProgressUseCase>().call(
        Get.find<BudgetLimitController>().budgets,
        limit: 4,
      );
      final firstRow = budgets.take(_columns).toList();
      final otherRows = budgets.skip(_columns).toList();
      final hasUnderThree = budgets.length < 3;

      guideline.bounceTrigger;
      final hasBadge =
          guideline.hasTaskActive('budget_limit') ||
          guideline.hasTaskActive('min_living');

      final Widget hero;
      final Widget body;
      if (hasUnderThree) {
        hero = const SizedBox.shrink();
        body = Padding(
          padding: EdgeInsets.only(top: context.respDim(16)),
          child: budgets.isEmpty
              ? CcSectionEmptyState(
                  message: el.tr(PrjLocaleKeys.budget_empty),
                  verticalPadding: 12,
                  horizontalPadding: CcPaddingParams.SPACE_LG,
                )
              : _buildFirstRow(context, firstRow),
        );
      } else {
        hero = _buildFirstRow(context, firstRow);
        body = _buildOtherRows(context, otherRows);
      }

      return Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SeamTicketSection(
            hero: hero,
            body: body,
            title: el.tr(PrjLocaleKeys.budget_this_month),
            actions: _buildTicketActions(context),
            badge: hasBadge
                ? PrjGuidelineBadge(
                    size: context.respDim(6),
                    label: guideline.bannerDescription,
                    labelAbove: false,
                    growRight: false,
                  )
                : null,
          ),
          const CcSpaceMD(),
        ],
      );
    });
  }

  Widget _buildCard(BuildContext context, BudgetLimitStatsEntity stats) {
    return CcBouncing(
      onTap: () => context.router.push(const BudgetLimitListRoute()),
      borderRadius: context.brMd,
      child: BudgetLimitGridCard(stats: stats, showDragHandle: false),
    );
  }

  /// Up to [_columns] cards in a row, the same size as the grid's cells.
  Widget _buildFirstRow(
    BuildContext context,
    List<BudgetLimitStatsEntity> row,
  ) {
    final gap = context.respDim(CcPaddingParams.PAGE_XS);

    return CcSymmetricPadding(
      horizontal: CcPaddingParams.SPACE_LG,
      child: SizedBox(
        height: context.respDim(110),
        child: Row(
          children: [
            for (var i = 0; i < _columns; i++) ...[
              if (i > 0) SizedBox(width: gap),
              Expanded(
                child: i < row.length
                    ? _buildCard(context, row[i])
                    : const SizedBox.shrink(),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildOtherRows(
    BuildContext context,
    List<BudgetLimitStatsEntity> rest,
  ) {
    return CcSymmetricPadding(
      horizontal: CcPaddingParams.SPACE_LG,
      child: GridView.builder(
        shrinkWrap: true,
        // A grid adds the window's bottom inset (the floating bar) to itself
        // unless told otherwise; the page already leaves that room.
        padding: EdgeInsets.zero,
        physics: const NeverScrollableScrollPhysics(),
        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: _columns,
          mainAxisExtent: context.respDim(110),
          crossAxisSpacing: context.respDim(CcPaddingParams.PAGE_XS),
          mainAxisSpacing: context.respDim(CcPaddingParams.PAGE_XS),
        ),
        itemCount: rest.length,
        itemBuilder: (context, i) => _buildCard(context, rest[i]),
      ),
    );
  }

  /// [SM] [add] [see all], after the title.
  Widget _buildTicketActions(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        const CcSpaceSM(),
        CcBouncing(
          onTap: () => _openAddBudget(context),
          child: const CcIconToken(Icons.add_circle_outline_rounded, size: 20),
        ),
        Obx(() {
          final hasBudgets =
              Get.find<BudgetLimitController>().budgets.isNotEmpty;
          if (!hasBudgets) return const SizedBox.shrink();

          return Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const CcSpaceXS(),
              CcTextButton(
                text: el.tr(PrjLocaleKeys.budget_see_all),
                onTap: () => context.router.push(const BudgetLimitListRoute()),
              ),
            ],
          );
        }),
      ],
    );
  }

  void _openAddBudget(BuildContext context) {
    CcAdaptiveBottomSheet.show<void>(
      context: context,
      builder: (_) => const AddBudgetLimitSheet(),
    );
  }
}
