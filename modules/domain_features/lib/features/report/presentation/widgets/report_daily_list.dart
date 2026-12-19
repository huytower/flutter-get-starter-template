import 'package:cc_sdk_ui/export_cc_sdk_ui.dart';
import 'package:domain_features/core/domain/entities/transaction_entity.dart';
import 'package:easy_localization/easy_localization.dart' as el;
import 'package:flutter/material.dart';
import 'package:message/export_message.dart';

import 'report_daily_group.dart';

class ReportDailyList extends StatefulWidget {
  const ReportDailyList({
    super.key,
    required this.transactions,
    required this.includeInvestmentAndLiability,
    required this.hasEditMode,
    this.reconciledUntil,
    this.focusTransactionId,
  });

  final List<TransactionEntity> transactions;
  final bool includeInvestmentAndLiability;
  final bool hasEditMode;
  final String? focusTransactionId;

  /// Latest reconciliation: edit/delete is offered only for transactions
  /// dated after it (unreconciled). Null when nothing was reconciled yet.
  final DateTime? reconciledUntil;

  @override
  State<ReportDailyList> createState() => _ReportDailyListState();
}

class _ReportDailyListState extends State<ReportDailyList> {
  int _start = 0;
  int _count = 20;
  int _totalDays = 0;
  String? _focus;
  ScrollPosition? _position;
  List<TransactionEntity> get transactions => widget.transactions;
  bool get includeInvestmentAndLiability =>
      widget.includeInvestmentAndLiability;
  bool get hasEditMode => widget.hasEditMode;
  String? get focusTransactionId => widget.focusTransactionId;
  DateTime? get reconciledUntil => widget.reconciledUntil;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _position?.removeListener(_loadNext);
    _position = Scrollable.maybeOf(context)?.position;
    _position?.addListener(_loadNext);
  }

  void _loadNext() {
    if (_position!.extentAfter < 400 &&
        _start + _count < _totalDays &&
        mounted) {
      setState(() => _count += 20);
    }
  }

  @override
  void dispose() {
    _position?.removeListener(_loadNext);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final filtered = transactions.where((tx) {
      return tx.amount != 0;
    }).toList();
    if (filtered.isEmpty) {
      return CcContentPadding(
        child: CcSectionEmptyState(
          message: el.tr(PrjLocaleKeys.report_no_expense),
        ),
      );
    }

    final activeFocusId = filtered.any((tx) => tx.id == focusTransactionId)
        ? focusTransactionId
        : null;
    final groups = <DateTime, List<TransactionEntity>>{};
    for (final tx in filtered) {
      final date = DateUtils.dateOnly(tx.date.toLocal());
      groups.putIfAbsent(date, () => []).add(tx);
    }

    final sortedDates = groups.keys.toList()..sort((a, b) => b.compareTo(a));

    if (_focus != activeFocusId) {
      _focus = activeFocusId;
      final index = sortedDates.indexWhere(
        (date) => groups[date]!.any((tx) => tx.id == activeFocusId),
      );
      _start = index < 0 ? 0 : (index ~/ 20) * 20;
      _count = 20;
    }
    _totalDays = sortedDates.length;
    final visibleDates = sortedDates.skip(_start).take(_count);
    final dayGroups = [
      for (final (index, date) in visibleDates.indexed)
        _clearStatusColumn(
          index == 0,
          ReportDailyGroup(
            key: ValueKey(date.toIso8601String()),
            date: date,
            transactions: groups[date]!,
            includeInvestmentAndLiability: includeInvestmentAndLiability,
            hasEditMode: hasEditMode,
            focusTransactionId: activeFocusId,
            reconciledUntil: reconciledUntil,
          ),
        ),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const CcSpaceMD(),
        if (_start > 0)
          TextButton(
            onPressed: () => setState(() {
              _start = (_start - 20).clamp(0, sortedDates.length);
              _count += 20;
            }),
            child: const CcPackIcon(Icons.keyboard_arrow_up_rounded),
          ),
        // Landscape tablet: days flow across three columns (newest first,
        // left to right) instead of one stretched list.
        if (CcTwoColumn.shouldUse(context))
          CcMaxWidth(
            maxWidth: CcTwoColumn.defaultMaxWidth,
            child: CcMultiColumn(children: dayGroups),
          )
        else
          ...dayGroups,
        if (_start + _count < sortedDates.length)
          TextButton(
            onPressed: () => setState(() => _count += 20),
            child: const CcPackIcon(Icons.keyboard_arrow_down_rounded),
          ),
      ],
    );
  }

  /// The first day stays clear of a flip cover's status column; the days after
  /// it run to the screen edge.
  Widget _clearStatusColumn(bool hasClear, Widget group) =>
      hasClear ? CcContentPadding(child: group) : group;
}
