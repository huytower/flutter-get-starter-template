import 'package:cc_sdk/export_cc_sdk.dart' hide getIt;
import 'package:cc_sdk_ui/export_cc_sdk_ui.dart';
import 'package:domain_features/core/domain/entities/transaction_entity.dart';
import 'package:easy_localization/easy_localization.dart' as el;
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:message/export_message.dart';
import 'package:theme/export_theme.dart';

import '../../../../core/currency/money_formatter.dart';
import '../../../../core/di/di.dart';
import '../../../wallet/presentation/get_x/wallet_controller.dart';
import '../../../wallet/presentation/widgets/wallet_display_name.dart';
import 'report_daily_list_helpers.dart';
import 'report_transaction_tile.dart';

class ReportDailyGroup extends StatefulWidget {
  const ReportDailyGroup({
    super.key,
    required this.date,
    required this.transactions,
    required this.includeInvestmentAndLiability,
    required this.hasEditMode,
    this.reconciledUntil,
    this.focusTransactionId,
  });

  final DateTime date;
  final List<TransactionEntity> transactions;
  final bool includeInvestmentAndLiability;
  final bool hasEditMode;
  final String? focusTransactionId;
  final DateTime? reconciledUntil;

  @override
  State<ReportDailyGroup> createState() => _ReportDailyGroupState();
}

class _ReportDailyGroupState extends State<ReportDailyGroup> {
  late bool _hasExpanded;
  final _focusedRow = GlobalKey();
  bool _hasScrolled = false;
  int _page = 0;
  static const _pageSize = 20;

  bool get _hasFocus =>
      widget.focusTransactionId != null &&
      widget.transactions.any(
        (transaction) => transaction.id == widget.focusTransactionId,
      );

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final groupDate = DateTime(
      widget.date.year,
      widget.date.month,
      widget.date.day,
    );
    final differenceInDays = today.difference(groupDate).inDays;

    // Recent 15 days: default expanded, otherwise collapsed
    final focusIndex = widget.transactions.indexWhere(
      (tx) => tx.id == widget.focusTransactionId,
    );
    if (focusIndex >= 0) _page = focusIndex ~/ _pageSize;
    _hasExpanded = widget.focusTransactionId != null
        ? _hasFocus
        : differenceInDays <= 15;
  }

  @override
  void didUpdateWidget(ReportDailyGroup oldWidget) {
    super.didUpdateWidget(oldWidget);
    final hadFocus =
        oldWidget.focusTransactionId != null &&
        oldWidget.transactions.any(
          (tx) => tx.id == oldWidget.focusTransactionId,
        );
    if (oldWidget.focusTransactionId != widget.focusTransactionId ||
        hadFocus != _hasFocus) {
      _hasScrolled = false;
      final index = widget.transactions.indexWhere(
        (tx) => tx.id == widget.focusTransactionId,
      );
      _page = index < 0 ? 0 : index ~/ _pageSize;
      _hasExpanded = widget.focusTransactionId != null
          ? _hasFocus
          : DateUtils.dateOnly(
                  DateTime.now(),
                ).difference(DateUtils.dateOnly(widget.date)).inDays <=
                15;
    }
  }

  void _toggleExpand() {
    setState(() {
      _hasExpanded = !_hasExpanded;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_hasFocus && _hasExpanded && !_hasScrolled) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted || _hasScrolled) return;
        final target = _focusedRow.currentContext;
        if (target == null) return;
        _hasScrolled = true;
        Future<void> reveal() async {
          if (!mounted) return;
          await Scrollable.ensureVisible(
            target,
            alignment: 0.16,
            duration: MediaQuery.disableAnimationsOf(context)
                ? Duration.zero
                : const Duration(milliseconds: 500),
            curve: Curves.easeInOutCubic,
          );
        }

        final animation = ModalRoute.of(context)?.animation;
        if (animation != null &&
            animation.status != AnimationStatus.completed) {
          void onStatus(AnimationStatus status) {
            if (status == AnimationStatus.completed) {
              animation.removeStatusListener(onStatus);
              if (mounted) reveal();
            }
          }

          animation.addStatusListener(onStatus);
        } else {
          reveal();
        }
      });
    }
    final walletController = Get.isRegistered<WalletController>()
        ? Get.find<WalletController>()
        : Get.put(getIt<WalletController>());

    final scheme = context.ccColorScheme;
    return Obx(() {
      final currencyCode = walletController.currencyCode.value;
      final totalDaily = computeDailyTotal(
        widget.transactions,
        includeInvestmentAndLiability: widget.includeInvestmentAndLiability,
      );

      final amountText = formatShortCurrencyWithSymbol(
        totalDaily,
        currencyCode: currencyCode,
      );
      '[ReportDailyGroup] date=${widget.date} totalDaily=$totalDaily currencyCode=$currencyCode formatted=$amountText'
          .Log('ReportDailyGroup');

      return Container(
        margin: EdgeInsets.only(bottom: context.respDim(16)),
        decoration: BoxDecoration(
          color: scheme.pageCardSurface(scheme.surfaceContainer),
          borderRadius: context.brLg,
        ),
        child: Column(
          children: [
            Padding(
              padding: EdgeInsets.all(
                context.respPadding(CcPaddingParams.SPACE_MD),
              ),
              child: Row(
                children: [
                  CcText(
                    el.DateFormat('dd').format(widget.date),
                    textStyle: context.ccTextTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const CcSpaceMD(),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Builder(
                              builder: (context) {
                                final weekdayNames = el
                                    .tr(PrjLocaleKeys.common_weekday_names)
                                    .split('|');
                                final weekdayIndex = widget.date.weekday - 1;
                                final weekdayText =
                                    (weekdayIndex >= 0 &&
                                        weekdayIndex < weekdayNames.length)
                                    ? weekdayNames[weekdayIndex]
                                    : el.DateFormat(
                                        'EEEE',
                                        context.locale.languageCode,
                                      ).format(widget.date);

                                return CcText(
                                  weekdayText,
                                  textStyle: context.ccTextTheme.titleSmall
                                      ?.copyWith(fontWeight: FontWeight.bold),
                                );
                              },
                            ),
                            const CcSpaceXS(),
                            CcIconButton.bouncing(
                              icon: CcPackIcon(
                                _hasExpanded
                                    ? Icons.keyboard_arrow_up_rounded
                                    : Icons.keyboard_arrow_down_rounded,
                                size: context.respIconSize(baseSize: 18),
                                color: context.ccColorScheme.primary,
                              ),
                              onTap: _toggleExpand,
                              width: context.respDim(24),
                              height: context.respDim(24),
                            ),
                          ],
                        ),
                        CcText(
                          el.DateFormat(
                            'MMMM, yyyy',
                            context.locale.languageCode,
                          ).format(widget.date),
                          textStyle: context.ccTextTheme.labelSmall?.copyWith(
                            color: context.ccColorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const CcSpaceSM(),
                  CcText(
                    amountText,
                    textStyle: context.ccTextTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                      color: totalDaily >= 0
                          ? context.ccStatusColors.success
                          : context.ccStatusColors.error,
                    ),
                  ),
                ],
              ),
            ),
            if (_hasExpanded) ...[
              CcDividerLine(
                color: context.ccColorScheme.outlineVariant.withValues(
                  alpha: 0.1,
                ),
              ),
              if (_page > 0)
                TextButton(
                  onPressed: () => setState(() => _page--),
                  child: const CcPackIcon(Icons.keyboard_arrow_up_rounded),
                ),
              for (final tx
                  in widget.transactions
                      .skip(_page * _pageSize)
                      .take(_pageSize))
                ReportTransactionTile(
                  key: tx.id == widget.focusTransactionId
                      ? _focusedRow
                      : ValueKey(tx.id),
                  transaction: tx,
                  hasHighlighted: tx.id == widget.focusTransactionId,
                  sourceName: walletController.wallets
                      .firstWhereOrNull((w) => w.id == tx.investmentWalletId)
                      ?.displayName(context),
                  hasEditMode: widget.hasEditMode,
                  reconciledUntil: widget.reconciledUntil,
                ),
              if ((_page + 1) * _pageSize < widget.transactions.length)
                TextButton(
                  onPressed: () => setState(() => _page++),
                  child: const CcPackIcon(Icons.keyboard_arrow_down_rounded),
                ),
            ],
          ],
        ),
      );
    });
  }
}
