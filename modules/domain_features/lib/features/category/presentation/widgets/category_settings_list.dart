import 'package:cc_sdk_ui/export_cc_sdk_ui.dart';
import 'package:domain_features/core/contracts/user_level_provider.dart';
import 'package:domain_features/core/domain/entities/category_entity.dart';
import 'package:easy_localization/easy_localization.dart' as el;
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:message/export_message.dart';
import 'package:theme/export_theme.dart';

import '../../../../core/di/di.dart';
import '../../data/datasources/local/category_seed.dart';
import '../../domain/entities/category_group_entity.dart';
import '../get_x/category_settings_controller.dart';

/// The expense / income / investment / debt-loan sections of the category
/// settings page. Investment and debt-loan show only once their feature is
/// unlocked.
class CategorySettingsList extends StatelessWidget {
  const CategorySettingsList({
    super.key,
    required this.controller,
    required this.sectionKeys,
  });

  final CategorySettingsController controller;

  /// Keys of each section header, so the page can scroll to one.
  final Map<String, GlobalKey> sectionKeys;

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      // Need to access pending to trigger rebuild on toggle
      controller.pending.length;
      final groups = controller.groups;
      const incomeGroups = CategorySeed.incomeGroups;
      const investmentGroups = CategorySeed.investmentGroups;
      const liabilityGroups = CategorySeed.liabilityGroups;

      final status = getIt<UserLevelProvider>().status;

      final sections = <Widget>[];

      sections.add(
        _buildHeader(
          context,
          el.tr(PrjLocaleKeys.category_expense_settings_title),
          key: sectionKeys[CategoryType.expense],
        ),
      );
      sections.addAll(_visible(groups, (g) => _buildExpenseGroup(context, g)));

      sections.add(
        _buildHeader(
          context,
          el.tr(PrjLocaleKeys.category_income_settings_title),
          key: sectionKeys[CategoryType.income],
          topPadding: 24,
        ),
      );
      sections.addAll(
        _visible(incomeGroups, (g) => _buildIncomeGroup(context, g)),
      );

      if (status.canUseInvestment) {
        sections.add(
          _buildHeader(
            context,
            el.tr(PrjLocaleKeys.category_investment_settings_title),
            key: sectionKeys[CategoryType.investment],
            topPadding: 24,
          ),
        );
        sections.addAll(
          _visible(investmentGroups, (g) => _buildInvestmentGroup(context, g)),
        );
      }

      if (status.canUseLiability) {
        sections.add(
          _buildHeader(
            context,
            el.tr(PrjLocaleKeys.category_debt_loan_settings_title),
            key: sectionKeys[CategoryType.liability],
            topPadding: 24,
          ),
        );
        sections.addAll(
          _visible(liabilityGroups, (g) => _buildLiabilityGroup(context, g)),
        );
      }

      // Built eagerly (not a lazy ListView) so every section header is laid
      // out and can be scrolled to; the list is a few dozen rows at most.
      return SingleChildScrollView(
        padding: EdgeInsets.only(bottom: context.respDim(100)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: sections,
        ),
      );
    });
  }

  Iterable<Widget> _visible<T>(Iterable<T> groups, Widget Function(T) build) =>
      groups.map(build).where((widget) => widget is! SizedBox);

  Widget _buildExpenseGroup(BuildContext context, CategoryGroupEntity group) {
    final cats = controller.byGroup[group.id] ?? [];
    if (cats.isEmpty) return const SizedBox.shrink();
    return _buildGroupSection(
      group: group,
      categories: cats,
      accentColor: context.expenseAccent,
    );
  }

  Widget _buildIncomeGroup(BuildContext context, CategoryGroupEntity group) {
    final cats = controller.incomeByGroup[group.id] ?? [];
    if (cats.isEmpty) return const SizedBox.shrink();
    return _buildGroupSection(
      group: group,
      categories: cats,
      accentColor: context.incomeAccent,
    );
  }

  Widget _buildLiabilityGroup(BuildContext context, CategoryGroupEntity group) {
    var cats = controller.liabilityByGroup[group.id] ?? [];
    if (cats.isEmpty) {
      cats = controller.liabilityByGroup.values.expand((e) => e).toList();
    }

    if (cats.isEmpty) return const SizedBox.shrink();
    return _buildGroupSection(
      group: group,
      categories: cats,
      accentColor: context.borrowAccent,
    );
  }

  Widget _buildInvestmentGroup(
    BuildContext context,
    CategoryGroupEntity group,
  ) {
    final cats = controller.investmentByGroup[group.id] ?? [];
    if (cats.isEmpty) return const SizedBox.shrink();
    return _buildGroupSection(
      group: group,
      categories: cats,
      accentColor: context.investmentAccent,
    );
  }

  Widget _buildGroupSection({
    required CategoryGroupEntity group,
    required List<CategoryEntity> categories,
    required Color accentColor,
  }) {
    return CcCategoryGroupSection(
      items: categories
          .map(
            (c) => CcCategoryGroupItem(
              label: el.tr(c.nameKey),
              iconCode: c.iconCode,
              iconFamily: c.iconFamily,
              originalData: c,
            ),
          )
          .toList(),
      hasEnabled: (item) =>
          controller.hasEnabled(item.originalData as CategoryEntity),
      onToggle: (item) =>
          controller.toggle(item.originalData as CategoryEntity),
      accentColor: accentColor,
    );
  }

  Widget _buildHeader(
    BuildContext context,
    String title, {
    Key? key,
    double topPadding = 8,
  }) {
    return CcPadding(
      key: key,
      CcText(
        title,
        textStyle: context.ccTextTheme.titleMedium?.copyWith(
          fontWeight: CcTypographyParams.bold,
          color: context.ccColorScheme.primary,
        ),
      ),
      CcPaddingParams.TITLE_XS,
      CcPaddingParams.PAGE_SM,
      CcPaddingParams.PAGE_SM,
      CcPaddingParams.TITLE_MD,
    );
  }
}
