import 'package:app_config/data/datasources/local/box/prj_hive_box.dart';
import 'package:app_config/data/datasources/local/box/prj_hive_opener.dart';
import 'package:hive_ce/hive_ce.dart';
import 'package:injectable/injectable.dart';

import '../../models/transaction_model.dart';

/// Local (Hive) persistence for transactions.
@lazySingleton
class TransactionLocalDataSource {
  @factoryMethod
  TransactionLocalDataSource() : _boxOverride = null;

  TransactionLocalDataSource.withBox(Box<TransactionModel> box)
    : _boxOverride = box;

  final Box<TransactionModel>? _boxOverride;
  Future<void> _pendingBatch = Future.value();

  Future<Box<TransactionModel>> get _box async {
    await _pendingBatch;
    return _openBox();
  }

  Future<Box<TransactionModel>> _openBox() async {
    if (_boxOverride != null) return _boxOverride;
    if (Hive.isBoxOpen(PrjHiveBox.TRANSACTION_BOX_NAME)) {
      return Hive.box<TransactionModel>(PrjHiveBox.TRANSACTION_BOX_NAME);
    }
    return PrjHiveOpener.openBox<TransactionModel>(
      PrjHiveBox.TRANSACTION_BOX_NAME,
    );
  }

  /// A single Hive frame makes the complete set visible together.
  Future<void> putAll(
    List<TransactionModel> models, {
    bool Function()? canWrite,
    bool Function()? hasCurrentSession,
  }) {
    final work = _pendingBatch.catchError((Object _) {}).then((_) async {
      final box = await _openBox();
      if (canWrite?.call() == false) throw StateError('Write cancelled');
      final changes = {for (final model in models) model.id!: model};
      final previous = {for (final key in changes.keys) key: box.get(key)};
      try {
        await box.putAll(changes);
        await box.flush();
        if (canWrite?.call() == false) throw StateError('Write cancelled');
      } catch (_) {
        // Logout owns cleanup after the session changes. Never restore its old snapshot.
        if (hasCurrentSession?.call() == false) rethrow;
        await box.putAll({
          for (final entry in previous.entries)
            if (entry.value != null) entry.key: entry.value!,
        });
        await box.deleteAll(
          previous.entries
              .where((entry) => entry.value == null)
              .map((entry) => entry.key),
        );
        await box.flush();
        rethrow;
      }
    });
    _pendingBatch = work.catchError((Object _) {});
    return work;
  }

  Future<List<TransactionModel>> getAll() async {
    final box = await _box;
    return box.values.toList();
  }

  Future<TransactionModel?> getById(String id) async {
    final box = await _box;
    return box.get(id);
  }

  Future<void> add(TransactionModel transaction) async {
    final box = await _box;
    await box.put(transaction.id, transaction);
  }

  Future<void> update(TransactionModel transaction) async {
    final box = await _box;
    await box.put(transaction.id, transaction);
  }

  Future<void> delete(String id) async {
    final box = await _box;
    await box.delete(id);
  }

  /// Marks every non-deleted transaction of [walletId] as soft-deleted.
  Future<void> softDeleteByWallet(String walletId, DateTime deletedAt) async {
    final box = await _box;
    // Also matches investmentWalletId so deleting an investment position
    // soft-deletes its Thu vào records too, even though those now live on a
    // liquid wallet's walletId rather than the position's.
    final targets = box.values
        .where(
          (m) =>
              (m.walletId == walletId || m.investmentWalletId == walletId) &&
              m.deletedAt == null,
        )
        .toList();
    // Through softDeleteByIds so each one is flagged for sync; otherwise the
    // next pull restores them from the cloud.
    await softDeleteByIds([
      for (final model in targets)
        if (model.id != null) model.id!,
    ], deletedAt);
  }

  /// Marks the non-deleted transactions with the given [ids] as soft-deleted
  /// and flags them for the next sync.
  Future<void> softDeleteByIds(List<String> ids, DateTime deletedAt) async {
    final box = await _box;
    final iso = deletedAt.toIso8601String();
    final changed = <TransactionModel>[];
    for (final id in ids) {
      final model = box.get(id);
      if (model == null || model.deletedAt != null) continue;
      changed.add(
        model
            .copyWith(deletedAt: iso)
            .copyWithSyncMetadata(model.syncMetadata.withLocalChange(id)),
      );
    }
    await putAll(changed);
  }

  Future<void> clear() async {
    final box = await _box;
    await box.clear();
  }
}
