import 'package:auto_route/auto_route.dart';
import 'package:cc_sdk_ui/export_cc_sdk_ui.dart';
import 'package:easy_localization/easy_localization.dart' as el;
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:message/export_message.dart';

import '../../../../core/get_x/prj_get_view.dart';
import '../../domain/report_range.dart';
import '../get_x/report_controller.dart';
import '../widgets/report_daily_detail_section.dart';

@RoutePage()
class ReportDailyDetailPage extends StatelessWidget {
  const ReportDailyDetailPage({super.key});

  @override
  Widget build(BuildContext context) => const _ReportDailyDetailView();
}

class _ReportDailyDetailView extends PrjGetView<ReportController> {
  const _ReportDailyDetailView();

  @override
  bool get enableBottomNavigationBar => false;

  /// "Báo cáo ngày theo tuần / 3 tháng / năm": follows the report's tab.
  String _title(ReportRange range) {
    final label = switch (range) {
      ReportRange.weekly => PrjLocaleKeys.report_weekly,
      ReportRange.monthly => PrjLocaleKeys.report_three_months,
      ReportRange.yearly => PrjLocaleKeys.report_yearly,
    };
    return el.tr(
      PrjLocaleKeys.report_daily_detail_by_range,
      namedArgs: {'range': el.tr(label).toLowerCase()},
    );
  }

  @override
  PreferredSizeWidget buildAppBar(BuildContext context) {
    return CcGradientAppBar.create(
      context,
      leading: Obx(
        () => CcIconButton.bouncing(
          icon: CcPackIcon(
            controller.hasEditMode.value
                ? Icons.close_rounded
                : Icons.arrow_back_ios_new_rounded,
            color: context.ccColorScheme.onPrimary,
            size: context.respIconSize(baseSize: 24),
          ),
          onTap: () => controller.onBack(context),
        ),
      ),
      title: Center(
        child: Obx(
          () => CcText(
            _title(controller.range.value),
            textStyle: context.ccTextTheme.titleMedium?.copyWith(
              color: context.ccColorScheme.onPrimary,
              fontWeight: CcTypographyParams.bold,
            ),
          ),
        ),
      ),
      actions: [
        Obx(() {
          if (!controller.userLevel.status.hasVip ||
              !controller.hasDailyTransactions) {
            return const SizedBox.shrink();
          }
          return CcIconButton.bouncing(
            onTap: () => controller.generateAiAdvice(context),
            tooltip: el.tr(PrjLocaleKeys.report_ai_advice_title),
            icon: CcPackIcon(
              Icons.auto_awesome,
              color: context.ccColorScheme.onPrimary,
              size: context.respIconSize(baseSize: 20),
            ),
          );
        }),
        const CcSpaceXS(),
        Obx(() {
          if (!controller.hasDailyTransactions) {
            return const SizedBox.shrink();
          }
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
                    : Icons.edit_rounded,
                key: ValueKey(controller.hasEditMode.value),
                color: context.ccColorScheme.onPrimary,
                size: context.respIconSize(baseSize: 20),
              ),
            ),
          );
        }),
      ],
    );
  }

  // The cards run to the screen edge on a flip phone cover: the page keeps the
  // side inset itself (CcSideSafeArea) instead of SafeArea padding it.
  @override
  bool get useSafeArea => false;

  @override
  Widget? buildContent(BuildContext context) {
    return Obx(
      () => PopScope(
        canPop: !controller.hasEditMode.value,
        onPopInvokedWithResult: (didPop, result) {
          if (!didPop) {
            controller.hasEditMode.value = false;
          }
        },
        child: CcSideSafeArea(
          bleedCoverEnd: true,
          padVertical: true,
          child: ListView(
            controller: controller.scrollController,
            padding: EdgeInsets.symmetric(
              horizontal: context.respPadding(CcPaddingParams.PAGE_XS),
            ),
            children: [ReportDailyDetailSection(controller: controller)],
          ),
        ),
      ),
    );
  }
}
