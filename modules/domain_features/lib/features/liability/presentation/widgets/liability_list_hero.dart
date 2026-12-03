import 'package:cc_sdk_ui/export_cc_sdk_ui.dart';
import 'package:domain_features/core/domain/entities/liability_entity.dart';
import 'package:easy_localization/easy_localization.dart' as el;
import 'package:flutter/material.dart';
import 'package:message/export_message.dart';
import 'package:theme/export_theme.dart';

/// The banner on top of a liability list page: the total still owed (borrow) or
/// still to collect (lend), in the style of the Budget Allocation hero card.
///
/// Padded like that page's hero stack, so the section ticket that overlaps its
/// bottom edge lines up with the one on the dashboard.
class LiabilityListHero extends StatelessWidget {
  const LiabilityListHero({
    super.key,
    required this.direction,
    required this.formattedValue,
  });

  /// A [LiabilityDirection] value.
  final String direction;

  /// The total, already formatted (or masked while balances are hidden).
  final String formattedValue;

  bool get _isLend => direction == LiabilityDirection.lend;

  @override
  Widget build(BuildContext context) {
    final liability = context.ccColorScheme.liability;

    return Padding(
      padding: EdgeInsets.fromLTRB(
        context.respPadding(CcPaddingParams.SPACE_LG),
        context.respPadding(CcPaddingParams.SPACE_MD),
        context.respPadding(CcPaddingParams.SPACE_LG),
        0,
      ),
      child: CcHeroBannerCard(
        title: el.tr(
          _isLend
              ? PrjLocaleKeys.liability_lend
              : PrjLocaleKeys.wallet_liabilities,
        ),
        formattedValue: formattedValue,
        subtitle: el.tr(
          _isLend
              ? PrjLocaleKeys.transaction_liability_category_lend_label
              : PrjLocaleKeys.wallet_liabilities_desc,
        ),
        valueIcon: _isLend ? Icons.handshake_outlined : Icons.waving_hand,
        bannerIconAsset: _isLend
            ? 'assets/icon/ic_lend.webp'
            : 'assets/icon/ic_borrow.webp',
        color: _isLend ? liability.withValues(alpha: 0.9) : liability,
        hasFront: true,
      ),
    );
  }
}
