part of 'financial_command_capture.dart';

extension _FinancialCommandCaptureRecords on FinancialCommandCapture {
  CapturedFinancialCommand? _capture<T>(
    String name,
    String boxName,
    String kind,
    String Function(T) id,
    Map<String, dynamic> Function(T) encode,
    Map<String, dynamic> Function(T) original,
    SyncStatus Function(T) status,
  ) {
    final box = _box<T>(boxName);
    for (final record in box?.values ?? <T>[]) {
      if (status(record) == SyncStatus.synced) continue;
      final key = id(record);
      return CapturedFinancialCommand(
        {
          'kind': kind,
          'record': {
            'id': key,
            ...FinancialCommandCapture._dates(encode(record)),
          },
        },
        {'$name/$key': original(record)},
      );
    }
    return null;
  }

  CapturedFinancialCommand? _transactions() {
    final box = _box<TransactionModel>(PrjHiveBox.TRANSACTION_BOX_NAME);
    final reconciliations = _box<ReconciliationModel>(
      PrjHiveBox.RECONCILIATION_BOX_NAME,
    );
    final adjustmentIds = <String>{
      for (final record in reconciliations?.values ?? <ReconciliationModel>[])
        if (record.syncMetadata.status != SyncStatus.synced)
          ...record.adjustmentTransactionIds,
    };
    for (final record in box?.values ?? <TransactionModel>[]) {
      if (record.syncMetadata.status == SyncStatus.synced ||
          adjustmentIds.contains(record.id))
        continue;
      final transferId = record.transferId;
      final group = transferId == null
          ? [record]
          : box!.values
                .where((other) => other.transferId == transferId)
                .toList();
      if (transferId != null && group.length != 2) {
        throw StateError('Incomplete local pair');
      }
      final proposal = {
        for (final item in group)
          'transactions/${item.id}': item.toFirestoreData(),
      };
      if (record.deletedAt != null) {
        return CapturedFinancialCommand({
          'kind': 'deleteTransactions',
          'ids': group.map((item) => item.id!).toList(),
        }, proposal);
      }
      return CapturedFinancialCommand({
        'kind': 'saveTransactions',
        'records': group
            .map(
              (item) => {
                'id': item.id,
                ...FinancialCommandCapture._dates(
                  item.toFirestoreData()..remove('deletedAt'),
                ),
              },
            )
            .toList(),
      }, proposal);
    }
    return null;
  }
}
