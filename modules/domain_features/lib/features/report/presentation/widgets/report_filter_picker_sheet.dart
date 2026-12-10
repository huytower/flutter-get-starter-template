import 'package:cc_sdk_ui/export_cc_sdk_ui.dart';
import 'package:domain_features/core/domain/entities/wallet_entity.dart';
import 'package:easy_localization/easy_localization.dart' as el;
import 'package:flutter/material.dart';
import 'package:message/export_message.dart';
import 'package:theme/export_theme.dart';

import '../get_x/report_controller.dart';
import 'report_filter_chip.dart';

class ReportFilterPickerSheet extends StatefulWidget {
  const ReportFilterPickerSheet({
    super.key,
    required this.wallets,
    required this.selectedWalletId,
    required this.selectedType,
  });

  final List<WalletEntity> wallets;
  final String? selectedWalletId;
  final ReportFilterType selectedType;

  static Future<({ReportFilterType type, String? walletId})?> show(
    BuildContext context, {
    required List<WalletEntity> wallets,
    required String? selectedWalletId,
    required ReportFilterType selectedType,
  }) {
    return CcAdaptiveBottomSheet.show<
      ({ReportFilterType type, String? walletId})
    >(
      context: context,
      backgroundColor: null,
      builder: (_) => ReportFilterPickerSheet(
        wallets: wallets,
        selectedWalletId: selectedWalletId,
        selectedType: selectedType,
      ),
    );
  }

  @override
  State<ReportFilterPickerSheet> createState() =>
      _ReportFilterPickerSheetState();
}

class _ReportFilterPickerSheetState extends State<ReportFilterPickerSheet> {
  late ReportFilterType _currentType = widget.selectedType;
  late String? _currentWalletId = widget.selectedWalletId;

  static const List<String> _liquidTypeOrder = [
    WalletType.cash,
    WalletType.bank,
    WalletType.ewallet,
    WalletType.emergencyFund,
  ];

  List<WalletEntity> get _orderedWallets {
    final sorted = [...widget.wallets];
    sorted.sort((a, b) {
      final aIdx = _liquidTypeOrder.indexOf(a.type);
      final bIdx = _liquidTypeOrder.indexOf(b.type);
      if (aIdx == -1 && bIdx == -1) {
        return a.name.toLowerCase().compareTo(b.name.toLowerCase());
      }
      if (aIdx == -1) return 1;
      if (bIdx == -1) return -1;
      final typeCompare = aIdx.compareTo(bIdx);
      if (typeCompare != 0) return typeCompare;
      return a.name.toLowerCase().compareTo(b.name.toLowerCase());
    });
    return sorted;
  }

  @override
  Widget build(BuildContext context) {
    final scheme = context.ccColorScheme;

    return CcPickerSheetFrame(
      title: el.tr(PrjLocaleKeys.common_edit),
      icon: Icons.tune_rounded,
      headerTrailing: CcTextButton(
        text: el.tr(PrjLocaleKeys.common_done),
        textColor: scheme.primary,
        onTap: () => Navigator.of(
          context,
        ).pop((type: _currentType, walletId: _currentWalletId)),
      ),
      hasScrollableBody: true,
      body: SingleChildScrollView(
        padding: EdgeInsets.symmetric(
          vertical: context.respPadding(CcPaddingParams.SPACE_MD),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildSectionHeader(
              context,
              el.tr(PrjLocaleKeys.report_filter_by_type),
            ),
            Padding(
              padding: EdgeInsets.symmetric(
                horizontal: context.respPadding(CcPaddingParams.PAGE_MD),
              ),
              child: Wrap(
                spacing: context.respDim(8),
                runSpacing: context.respDim(8),
                children: [
                  _buildTypeRow(
                    context,
                    ReportFilterType.all,
                    icon: Icons.apps_rounded,
                    label: el.tr(PrjLocaleKeys.report_filter_all_types),
                  ),
                  _buildTypeRow(
                    context,
                    ReportFilterType.expense,
                    icon: Icons.south_west,
                    label: el.tr(PrjLocaleKeys.common_expense),
                    color: scheme.error,
                  ),
                  _buildTypeRow(
                    context,
                    ReportFilterType.income,
                    icon: Icons.north_east,
                    label: el.tr(PrjLocaleKeys.common_income),
                    color: context.ccStatusColors.success,
                  ),
                  _buildTypeRow(
                    context,
                    ReportFilterType.investment,
                    icon: Icons.eco_outlined,
                    label: el.tr(PrjLocaleKeys.transaction_investment),
                    color: scheme.investment,
                  ),
                  _buildTypeRow(
                    context,
                    ReportFilterType.liability,
                    iconAsset: 'assets/icon/ic_borrow.webp',
                    label: el.tr(PrjLocaleKeys.liability_title),
                    color: scheme.liability,
                  ),
                  _buildTypeRow(
                    context,
                    ReportFilterType.lend,
                    iconAsset: 'assets/icon/ic_lend.webp',
                    label: el.tr(PrjLocaleKeys.liability_lend),
                    color: scheme.liabilitySecondary,
                  ),
                ],
              ),
            ),

            const CcSpaceLG(),
            _buildSectionHeader(
              context,
              el.tr(PrjLocaleKeys.report_filter_by_wallet),
            ),
            Padding(
              padding: EdgeInsets.symmetric(
                horizontal: context.respPadding(CcPaddingParams.PAGE_MD),
              ),
              child: Wrap(
                spacing: context.respDim(8),
                runSpacing: context.respDim(8),
                children: [
                  _buildWalletRow(
                    context,
                    null,
                    Icons.account_balance_wallet_outlined,
                    el.tr(PrjLocaleKeys.report_filter_all_wallets),
                  ),
                  for (final wallet in _orderedWallets)
                    _buildWalletRow(
                      context,
                      wallet.id,
                      iconDataFromCode(wallet.iconCode),
                      wallet.name,
                    ),
                ],
              ),
            ),
            const CcSpaceLG(),
          ],
        ),
      ),
    );
  }

  Widget _buildSectionHeader(BuildContext context, String title) {
    return Padding(
      padding: EdgeInsets.symmetric(
        horizontal: context.respPadding(CcPaddingParams.PAGE_MD),
        vertical: context.respPadding(CcPaddingParams.SPACE_XS),
      ),
      child: CcText(
        title,
        textStyle: context.ccTextTheme.labelMedium?.copyWith(
          color: context.ccColorScheme.primary,
          fontWeight: CcTypographyParams.bold,
        ),
      ),
    );
  }

  Widget _buildTypeRow(
    BuildContext context,
    ReportFilterType type, {
    IconData? icon,
    String? iconAsset,
    required String label,
    Color? color,
  }) {
    return ReportFilterChip(
      label: label,
      icon: icon,
      iconAsset: iconAsset,
      color: color,
      hasSelected: _currentType == type,
      onTap: () => setState(() => _currentType = type),
    );
  }

  Widget _buildWalletRow(
    BuildContext context,
    String? walletId,
    IconData icon,
    String label,
  ) {
    return ReportFilterChip(
      label: label,
      icon: icon,
      hasSelected: _currentWalletId == walletId,
      onTap: () => setState(() => _currentWalletId = walletId),
    );
  }
}
