import 'package:cc_sdk_ui/export_cc_sdk_ui.dart';
import 'package:domain_features/core/domain/entities/liability_entity.dart';
import 'package:easy_localization/easy_localization.dart' as el;
import 'package:flutter/material.dart';
import 'package:message/export_message.dart';
import 'package:theme/export_theme.dart';

import '../../../../core/budget/budget_name_helper.dart';
import '../../../../core/presentation/helper/transaction_form_helpers.dart';
import '../../../../core/presentation/widgets/category/category_pop_icons.dart';
import '../../domain/entities/liability_balance_entity.dart';

/// Glassy card for one borrowing or lending item of the liability list pages.
///
/// The same card serves both sides: [direction] only picks the wording, the
/// icons and the colour of the remaining amount. It takes the height its
/// content needs, so it follows the text scale and a two-line name.
class LiabilityBalanceCard extends StatelessWidget {
  const LiabilityBalanceCard({
    super.key,
    required this.balance,
    required this.direction,
    this.hasEditMode = false,
    this.canDelete = true,
    this.onEdit,
    this.onDelete,
  });

  final LiabilityBalanceEntity balance;

  /// A [LiabilityDirection] value.
  final String direction;
  final bool hasEditMode;
  final bool canDelete;
  final VoidCallback? onEdit;
  final VoidCallback? onDelete;

  bool get _isLend => direction == LiabilityDirection.lend;

  @override
  Widget build(BuildContext context) {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        _buildMainCard(context),
        if (hasEditMode) ..._buildEditBadges(context),
      ],
    );
  }

  Widget _buildMainCard(BuildContext context) {
    final scheme = context.ccColorScheme;
    final liability = balance.liability;

    // Same glass as CcEditableListItem (investment list): a glassy gradient
    // under a subtle border and a soft shadow.
    return Stack(
      clipBehavior: Clip.none,
      children: [
        const Positioned.fill(child: CcGlassyGradientBackground()),
        Container(
          width: double.infinity,
          padding: EdgeInsets.all(context.respDim(12)),
          decoration: BoxDecoration(
            borderRadius: context.brLg,
            border: context.borderSubtle,
            boxShadow: context.softShadow,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _buildHeader(context, liability),
              const CcSpaceMD(),
              _buildRemainingSection(context, liability),
              const CcSpaceMD(),
              CcDividerLine(color: scheme.onSurface.withValues(alpha: 0.08)),
              const CcSpaceSM(),
              _buildStatRow(
                context,
                asset: _isLend
                    ? 'assets/icon/ic_borrow.webp'
                    : 'assets/icon/ic_lend.webp',
                label: _isLend
                    ? '${el.tr(PrjLocaleKeys.liability_received)}: '
                    : el.tr(PrjLocaleKeys.liability_repaid_prefix),
                amount: balance.effectiveRepaidAmount,
                currencyCode: liability.currencyCode,
              ),
              const CcSpaceXS(),
              _buildStatRow(
                context,
                asset: _isLend
                    ? 'assets/icon/ic_lend.webp'
                    : 'assets/icon/ic_borrow.webp',
                label: _isLend
                    ? '${el.tr(PrjLocaleKeys.liability_total_lend)}: '
                    : el.tr(PrjLocaleKeys.liability_borrow_prefix),
                amount: liability.principalAmount,
                currencyCode: liability.currencyCode,
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildHeader(BuildContext context, LiabilityEntity liability) {
    final scheme = context.ccColorScheme;

    return Row(
      children: [
        Container(
          width: context.respDim(28),
          height: context.respDim(28),
          decoration: BoxDecoration(
            color: scheme.primaryContainer.withValues(alpha: 0.4),
            shape: BoxShape.circle,
          ),
          child: Center(
            child: PrjStyleIcon(
              popIcon: CategoryPopIcons.ofCode(liability.categoryIconCode),
              popSize: context.respDim(24),
              child: CcIconToken(
                iconDataFromCode(
                  liability.categoryIconCode ?? 0,
                  fontFamily: liability.categoryIconFamily,
                ),
                size: context.respIconSize(baseSize: 14),
                color: scheme.primary,
              ),
            ),
          ),
        ),
        const CcSpaceSM(),
        Expanded(
          child: CcText(
            BudgetNameHelper.getDisplayName(
              name: liability.categoryLabel,
              categoryNameKey: liability.categoryNameKey,
            ),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            textStyle: context.ccTextTheme.labelLarge?.copyWith(
              fontWeight: CcTypographyParams.bold,
              color: scheme.onSurface,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildRemainingSection(
    BuildContext context,
    LiabilityEntity liability,
  ) {
    final scheme = context.ccColorScheme;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        CcText(
          TransactionFormHelpers.formatShortWithSymbol(
            balance.remainingToShow,
            currencyCode: liability.currencyCode,
          ),
          align: Alignment.center,
          textAlign: TextAlign.center,
          textStyle: context.ccTextTheme.headlineLarge?.copyWith(
            fontWeight: CcTypographyParams.bold,
            color: _isLend ? scheme.primary : scheme.onSurface,
          ),
        ),
        const CcSpaceXS(),
        CcText(
          el.tr(
            _isLend
                ? PrjLocaleKeys.liability_to_collect
                : PrjLocaleKeys.liability_remaining_balance,
          ),
          align: Alignment.center,
          textAlign: TextAlign.center,
          textStyle: context.ccTextTheme.labelSmall?.copyWith(
            color: scheme.onSurfaceVariant.withValues(alpha: 0.75),
            fontWeight: CcTypographyParams.medium,
          ),
        ),
      ],
    );
  }

  Widget _buildStatRow(
    BuildContext context, {
    required String asset,
    required String label,
    required int amount,
    required String currencyCode,
  }) {
    final scheme = context.ccColorScheme;
    final style = context.ccTextTheme.labelSmall?.copyWith(
      color: scheme.onSurface,
    );

    return Row(
      children: [
        Image.asset(
          asset,
          width: context.respIconSize(baseSize: 18),
          height: context.respIconSize(baseSize: 18),
        ),
        const CcSpaceXS(),
        Expanded(
          child: RichText(
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            text: TextSpan(
              style: style,
              children: [
                TextSpan(text: label),
                TextSpan(
                  text: TransactionFormHelpers.formatShortWithSymbol(
                    amount,
                    currencyCode: currencyCode,
                  ),
                  style: style?.copyWith(fontWeight: CcTypographyParams.bold),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  List<Widget> _buildEditBadges(BuildContext context) {
    final scheme = context.ccColorScheme;
    final offset = context.respDim(-4);

    return [
      if (canDelete)
        Positioned(
          top: offset,
          left: offset,
          child: CcEditBadge(
            icon: Icons.remove,
            color: scheme.error,
            foregroundColor: scheme.onError,
            onTap: onDelete,
          ),
        ),
      Positioned(
        top: offset,
        right: offset,
        child: CcEditBadge(
          icon: Icons.edit,
          color: scheme.primary,
          foregroundColor: scheme.onPrimary,
          onTap: onEdit,
        ),
      ),
    ];
  }
}
