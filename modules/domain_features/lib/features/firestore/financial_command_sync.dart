import 'dart:async';

import 'package:injectable/injectable.dart';

import '../../core/data/sync/financial_command_remote.dart';
import '../../core/domain/services/financial_write_batch.dart';
import 'financial_command_cache.dart';
import 'financial_command_capture.dart';
import 'financial_command_entry.dart';
import 'financial_command_projection.dart';

/// Owns the confirmed revision and one immutable in-flight request per account.
@lazySingleton
class FinancialCommandSync {
  FinancialCommandSync(
    this._remote,
    this._cache,
    this._capture,
    this._projection,
    this.writeBatch,
  );

  final FinancialCommandRemote _remote;
  final FinancialCommandCache _cache;
  final FinancialCommandCapture _capture;
  final FinancialCommandProjection _projection;
  final FinancialWriteBatch writeBatch;
  StreamSubscription<void>? _subscription;
  String? _watchedOwner;

  List<FinancialCommandEntry> rejections(String ownerId) =>
      _cache.open(ownerId).entries.where((entry) => entry.hasRejected).toList();

  List<FinancialCommandEntry> entries(String ownerId) =>
      _cache.open(ownerId).entries;

  Future<bool> requestCurrency(
    String ownerId,
    String currencyCode,
    bool Function() hasCurrentSession,
  ) {
    final work = _tail.then((_) async {
      final handled = await _synchronize(ownerId, hasCurrentSession);
      if (!handled || !hasCurrentSession()) return handled;
      final outbox = _cache.open(ownerId);
      if (outbox.entries.isNotEmpty) {
        throw StateError('Resolve existing proposals before changing currency');
      }
      await outbox.enqueue({
        'kind': 'setCurrency',
        'currencyCode': currencyCode,
      });
      await _synchronize(ownerId, hasCurrentSession);
      return true;
    });
    _tail = work.then<void>((_) {}, onError: (Object _, StackTrace _) {});
    return work;
  }

  int pendingCount(String ownerId) => _cache.open(ownerId).entries.length;

  void watch(
    String ownerId,
    bool Function() hasCurrentSession,
    void Function() onResult,
  ) {
    if (_watchedOwner == ownerId) return;
    unawaited(_subscription?.cancel());
    _watchedOwner = ownerId;
    _subscription = _remote
        .results(ownerId)
        .listen(
          (_) {
            if (hasCurrentSession()) onResult();
          },
          onError: (Object _) {
            // Requests remain durable. Connectivity/manual sync retries the read.
          },
        );
  }

  void stop() {
    _watchedOwner = null;
    unawaited(_subscription?.cancel());
    _subscription = null;
  }

  Future<void> _tail = Future.value();

  Future<bool> synchronize(String ownerId, bool Function() hasCurrentSession) {
    final work = _tail.then((_) => _synchronize(ownerId, hasCurrentSession));
    _tail = work.then<void>((_) {}, onError: (Object _, StackTrace _) {});
    return work;
  }

  /// false means a legacy account; an unavailable server never falls back.
  Future<bool> _synchronize(
    String ownerId,
    bool Function() hasCurrentSession,
  ) async {
    await writeBatch.finished;
    if (!hasCurrentSession()) return true;
    final state = await _remote.state(ownerId);
    if (!hasCurrentSession()) return true;
    if (state == null) return false;
    if (state['protocol'] != 1 || state['status'] != 'active') {
      throw StateError('Financial migration required');
    }
    final outbox = _cache.open(ownerId);
    if (outbox.revision == null) {
      final snapshot = await _remote.snapshot(ownerId, hasCurrentSession);
      if (_capture.hasPendingRecords &&
          (state['revision'] != 0 || _hasCloudRecords(snapshot))) {
        throw StateError('Pending legacy records require migration review');
      }
      if (!hasCurrentSession()) return true;
      await _projection.apply(snapshot, {}, hasCurrentSession);
      if (!hasCurrentSession()) return true;
      await _cache.saveConfirmed(ownerId, snapshot);
      await outbox.adopt(Map<String, dynamic>.from(snapshot['state'] as Map));
    }
    if (outbox.hasRejected) {
      final snapshot = await _remote.snapshot(ownerId, hasCurrentSession);
      if (!hasCurrentSession()) return true;
      for (final entry in outbox.entries.where((entry) => entry.hasRejected)) {
        await _projection.apply(snapshot, entry.proposal, hasCurrentSession);
      }
      if (hasCurrentSession()) await _cache.saveConfirmed(ownerId, snapshot);
      return true;
    }
    while (hasCurrentSession()) {
      var entries = outbox.entries;
      if (entries.isEmpty) {
        final captured = _capture.next(ownerId);
        if (captured == null) {
          final snapshot = await _remote.snapshot(ownerId, hasCurrentSession);
          if (!hasCurrentSession()) return true;
          await _projection.apply(snapshot, {}, hasCurrentSession);
          if (!hasCurrentSession()) return true;
          await _cache.saveConfirmed(ownerId, snapshot);
          if (!_capture.hasPendingRecords) {
            await outbox.adopt(
              Map<String, dynamic>.from(snapshot['state'] as Map),
            );
          }
          return true;
        }
        await outbox.enqueue(
          captured.operation,
          operationId: captured.operationId,
          proposal: captured.proposal,
        );
        entries = outbox.entries;
      }
      final entry = entries.first;
      if (entry.hasPending) {
        final result = await _remote.submit(
          userId: ownerId,
          operationId: entry.id,
          request: entry.request,
          hasCurrentSession: hasCurrentSession,
        );
        if (!hasCurrentSession() || result == null) return true;
        await outbox.complete(entry.id, result);
      }
      final completed = outbox.entries.first;
      final snapshot = await _remote.snapshot(ownerId, hasCurrentSession);
      if (!hasCurrentSession()) return true;
      await _projection.apply(snapshot, completed.proposal, hasCurrentSession);
      if (!hasCurrentSession()) return true;
      await _cache.saveConfirmed(ownerId, snapshot);
      if (completed.hasRejected) return true;
      await outbox.acknowledgeAccepted(completed.id);
    }
    return true;
  }

  Future<void> dismissRejected(String ownerId, String id) async {
    final outbox = _cache.open(ownerId);
    await outbox.dismissRejected(id);
    if (!outbox.hasPending && !outbox.hasRejected) {
      final confirmed = _cache.confirmed(ownerId);
      if (confirmed != null) {
        await outbox.adopt(
          Map<String, dynamic>.from(confirmed['state'] as Map),
        );
      }
    }
  }

  bool _hasCloudRecords(Map<String, dynamic> snapshot) => [
    'wallets',
    'transactions',
    'loans',
    'reconciliations',
  ].any((name) => (snapshot[name] as Map).isNotEmpty);
}
