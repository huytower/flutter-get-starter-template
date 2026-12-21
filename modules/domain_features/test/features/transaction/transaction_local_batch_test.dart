import 'package:domain_features/features/transaction/data/datasources/local/transaction_local_datasource.dart';
import 'package:domain_features/features/transaction/data/models/transaction_model.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce/hive_ce.dart';

class _Box extends Fake implements Box<TransactionModel> {
  final records = <String, TransactionModel>{};
  bool hasFailed = false;

  @override
  TransactionModel? get(dynamic key, {TransactionModel? defaultValue}) =>
      records[key];

  @override
  Future<void> putAll(Map<dynamic, TransactionModel> entries) async {
    if (!hasFailed) {
      hasFailed = true;
      records[entries.keys.first as String] = entries.values.first;
      throw StateError('disk write failed between legs');
    }
    for (final entry in entries.entries) {
      records[entry.key as String] = entry.value;
    }
  }

  @override
  Future<void> deleteAll(Iterable<dynamic> keys) async {
    keys.forEach(records.remove);
  }

  @override
  Future<void> flush() async {}
}

void main() {
  test('failed creation leaves neither leg', () async {
    final box = _Box();
    final local = TransactionLocalDataSource.withBox(box);
    await expectLater(
      local.putAll([
        TransactionModel(id: 'out', amount: 100),
        TransactionModel(id: 'in', amount: 100),
      ]),
      throwsStateError,
    );
    expect(box.records, isEmpty);
  });

  test('failed edit restores both previous amounts', () async {
    final box = _Box();
    box.records.addAll({
      'out': TransactionModel(id: 'out', amount: 100),
      'in': TransactionModel(id: 'in', amount: 100),
    });
    final local = TransactionLocalDataSource.withBox(box);
    await expectLater(
      local.putAll([
        TransactionModel(id: 'out', amount: 200),
        TransactionModel(id: 'in', amount: 200),
      ]),
      throwsStateError,
    );
    expect(box.records.values.map((record) => record.amount), [100, 100]);
  });
}
