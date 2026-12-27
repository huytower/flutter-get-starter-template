import 'package:cc_sdk_ui/export_cc_sdk_ui.dart';
import 'package:easy_localization/easy_localization.dart' as el;
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:message/export_message.dart';

import '../../../../core/currency/money_formatter.dart';
import '../../../firestore/financial_command_entry.dart';
import '../../../firestore/financial_data_sync_service.dart';

class FinancialCommandStatusCard extends StatelessWidget {
  const FinancialCommandStatusCard({super.key, required this.service});
  final FinancialDataSyncService service;

  @override
  Widget build(BuildContext context) => Obx(() {
    service.hasSyncing.value;
    final entries = service.financialCommands;
    if (entries.isEmpty) return const SizedBox.shrink();
    return Card(
      child: Padding(
        padding: EdgeInsets.all(context.respDim(CcPaddingParams.SPACE_LG)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              el.tr(PrjLocaleKeys.financial_commands_title),
              style: context.ccTextTheme.titleMedium,
            ),
            for (final entry in entries) ...[
              const CcSpaceMD(),
              Text(
                el.tr(
                  'financial_commands.${(entry.request['operation'] as Map)['kind']}',
                ),
                style: context.ccTextTheme.titleSmall,
              ),
              const CcSpaceSM(),
              Text(
                el.tr(
                  entry.hasRejected
                      ? PrjLocaleKeys.financial_commands_rejected
                      : PrjLocaleKeys.financial_commands_pending,
                ),
                style: context.ccTextTheme.bodyMedium,
              ),
              if (entry.hasRejected) ...[
                const CcSpaceSM(),
                Text(
                  el.tr(_reason(entry.result?['code'] as String?)),
                  style: context.ccTextTheme.bodySmall,
                ),
                ExpansionTile(
                  trailing: const CcPackIcon(Icons.expand_more),
                  title: Text(
                    el.tr(PrjLocaleKeys.financial_commands_details),
                    style: context.ccTextTheme.bodyMedium,
                  ),
                  children: _proposal(context, entry),
                ),
                TextButton(
                  onPressed: () => _discard(context, entry.id),
                  child: Text(el.tr(PrjLocaleKeys.financial_commands_discard)),
                ),
              ],
            ],
          ],
        ),
      ),
    );
  });

  String _reason(String? code) => switch (code) {
    'revision-conflict' => PrjLocaleKeys.financial_commands_conflict,
    'closed-period' => PrjLocaleKeys.financial_commands_closed,
    _ => PrjLocaleKeys.financial_commands_invalid,
  };

  List<Widget> _proposal(BuildContext context, FinancialCommandEntry entry) {
    final operation = entry.request['operation'] as Map;
    final records = operation['records'] is List
        ? operation['records'] as List
        : [operation['record'] ?? operation];
    return [
      for (final value in records.whereType<Map>())
        Padding(
          padding: EdgeInsets.all(context.respDim(CcPaddingParams.SPACE_SM)),
          child: SelectableText(
            [
              value['name'] ?? value['category'] ?? value['currencyCode'],
              value['note'],
              value['date'],
              if (value['amount'] is num)
                MoneyFormatter.formatWithSymbol(
                  value['amount'] as num,
                  currencyCode: value['currencyCode'] as String?,
                ),
            ].where((value) => value != null).join(' · '),
            style: context.ccTextTheme.bodyMedium,
          ),
        ),
    ];
  }

  Future<void> _discard(BuildContext context, String id) async {
    final confirmed = await CcAdaptiveBottomSheet.show<bool>(
      context: context,
      builder: (context) => CcPickerSheetFrame(
        title: el.tr(PrjLocaleKeys.financial_commands_discard),
        onConfirm: () => Navigator.of(context).pop(true),
        body: Padding(
          padding: EdgeInsets.all(context.respDim(CcPaddingParams.SPACE_LG)),
          child: Text(
            el.tr(PrjLocaleKeys.financial_commands_discard_message),
            style: context.ccTextTheme.bodyMedium,
          ),
        ),
      ),
    );
    if (confirmed == true) await service.dismissFinancialProposal(id);
  }
}
