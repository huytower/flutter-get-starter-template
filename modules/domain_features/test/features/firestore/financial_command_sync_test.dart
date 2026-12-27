import 'dart:convert';

import 'package:domain_features/core/data/sync/financial_command_remote.dart';
import 'package:domain_features/core/domain/services/financial_write_batch.dart';
import 'package:domain_features/features/firestore/captured_financial_command.dart';
import 'package:domain_features/features/firestore/financial_command_cache.dart';
import 'package:domain_features/features/firestore/financial_command_capture.dart';
import 'package:domain_features/features/firestore/financial_command_outbox.dart';
import 'package:domain_features/features/firestore/financial_command_projection.dart';
import 'package:domain_features/features/firestore/financial_command_sync.dart';
import 'package:flutter_test/flutter_test.dart';

class _Cache extends FinancialCommandCache {
  String? encoded;
  Map<String, dynamic>? snapshot;
  @override
  FinancialCommandOutbox open(String ownerId) => FinancialCommandOutbox(
    encoded: encoded,
    ownerId: ownerId,
    persist: (value) async => encoded = value,
  );
  @override
  Map<String, dynamic>? confirmed(String ownerId) => snapshot;
  @override
  Future<void> saveConfirmed(
    String ownerId,
    Map<String, dynamic> value,
  ) async => snapshot = value;
}

class _Capture extends FinancialCommandCapture {
  _Capture(super.cache);
  bool pending = false;
  @override
  bool get hasPendingRecords => pending;
  @override
  CapturedFinancialCommand? next(String ownerId) => pending
      ? const CapturedFinancialCommand(
          {
            'kind': 'saveTransactions',
            'records': [
              {'id': 'coffee', 'amount': 50000},
            ],
          },
          {
            'transactions/coffee': {'amount': 50000},
          },
        )
      : null;
}

class _Projection extends FinancialCommandProjection {
  _Projection(this.capture);
  final _Capture capture;
  int applied = 0;
  @override
  Future<void> apply(
    Map<String, dynamic> snapshot,
    Map<String, dynamic> proposal,
    bool Function() hasCurrentSession,
  ) async {
    if (hasCurrentSession() && proposal.containsKey('transactions/coffee')) {
      capture.pending = false;
      applied++;
    }
  }
}

class _Remote implements FinancialCommandRemote {
  final requests = <String, Map<String, dynamic>>{};
  final resultsById = <String, Map<String, dynamic>>{};
  int revision = 0;
  bool failNetwork = false;
  int submits = 0;
  Map<String, dynamic> get current => {
    'protocol': 1,
    'status': 'active',
    'revision': revision,
    'currencyCode': 'VND',
    'auditDay': 6,
    'hasEverReconciled': false,
  };
  @override
  Future<Map<String, dynamic>?> state(String userId) async => current;
  @override
  Future<Map<String, dynamic>> snapshot(
    String userId,
    bool Function() active,
  ) async => {
    'state': current,
    for (final name in [
      'wallets',
      'transactions',
      'loans',
      'reconciliations',
      'budgets',
      'categories',
      'profile',
    ])
      name: <String, dynamic>{},
  };
  @override
  Future<Map<String, dynamic>?> submit({
    required String userId,
    required String operationId,
    required Map<String, dynamic> request,
    required bool Function() hasCurrentSession,
  }) async {
    submits++;
    if (failNetwork) throw StateError('temporary offline');
    if (!hasCurrentSession()) throw StateError('session ended');
    final key = '$userId/$operationId';
    if (requests.containsKey(key) &&
        jsonEncode(requests[key]) != jsonEncode(request)) {
      throw StateError('changed request identity');
    }
    requests[key] = Map.from(request);
    return resultsById[key];
  }

  @override
  Stream<void> results(String userId) => const Stream.empty();
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  late _Cache cache;
  late _Capture capture;
  late _Remote remote;
  late _Projection projection;
  late FinancialCommandSync sync;
  setUp(() async {
    cache = _Cache();
    capture = _Capture(cache);
    remote = _Remote();
    projection = _Projection(capture);
    sync = FinancialCommandSync(
      remote,
      cache,
      capture,
      projection,
      FinancialWriteBatch(),
    );
    expect(await sync.synchronize('A', () => true), isTrue);
  });
  test(
    'unknown commit result retries the same durable command after restart',
    () async {
      capture.pending = true;
      await sync.synchronize('A', () => true);
      final original = remote.requests.keys.single;
      final restarted = FinancialCommandSync(
        remote,
        cache,
        capture,
        projection,
        FinancialWriteBatch(),
      );
      await restarted.synchronize('A', () => true);
      expect(remote.requests.keys.single, original);
      remote.revision = 1;
      remote.resultsById[original] = {'status': 'accepted', 'revision': 1};
      await restarted.synchronize('A', () => true);
      expect(cache.open('A').entries, isEmpty);
      expect(cache.open('A').revision, 1);
      expect(projection.applied, 1);
    },
  );
  test(
    'rejected stale proposal restores confirmed view without retry or silent rebase',
    () async {
      capture.pending = true;
      await sync.synchronize('A', () => true);
      final key = remote.requests.keys.single;
      remote.revision = 2;
      remote.resultsById[key] = {
        'status': 'rejected',
        'code': 'revision-conflict',
        'revision': 2,
      };
      await sync.synchronize('A', () => true);
      final count = remote.submits;
      await sync.synchronize('A', () => true);
      expect(remote.submits, count);
      expect(cache.open('A').revision, 0);
      final rejected = cache.open('A').entries.single;
      expect(rejected.proposal['transactions/coffee'], {'amount': 50000});
      expect(projection.applied, greaterThanOrEqualTo(1));
      await sync.dismissRejected('A', rejected.id);
      expect(cache.open('A').revision, 2);
    },
  );
  test(
    'currency request remains durable until server confirmation and cannot overtake a proposal',
    () async {
      expect(await sync.requestCurrency('A', 'USD', () => true), isTrue);
      final entry = cache.open('A').entries.single;
      expect(entry.request['operation'], {
        'kind': 'setCurrency',
        'currencyCode': 'USD',
      });
      expect(entry.request['expectedRevision'], 0);
      await expectLater(
        sync.requestCurrency('A', 'EUR', () => true),
        throwsStateError,
      );
      remote.revision = 1;
      remote.resultsById[remote.requests.keys.single] = {
        'status': 'accepted',
        'revision': 1,
      };
      await sync.synchronize('A', () => true);
      expect(cache.open('A').entries, isEmpty);
    },
  );

  test(
    'ended session cannot queue a currency change for another owner',
    () async {
      expect(await sync.requestCurrency('A', 'USD', () => false), isTrue);
      expect(cache.open('A').entries, isEmpty);
      expect(remote.requests, isEmpty);
    },
  );

  test('network failure preserves queue; no legacy fallback', () async {
    capture.pending = true;
    remote.failNetwork = true;
    await expectLater(sync.synchronize('A', () => true), throwsStateError);
    final id = cache.open('A').entries.single.id;
    remote.failNetwork = false;
    await sync.synchronize('A', () => true);
    expect(remote.requests.keys.single, 'A/$id');
  });
  test('concurrent push and pull share one command identity', () async {
    capture.pending = true;
    await Future.wait([
      sync.synchronize('A', () => true),
      sync.synchronize('A', () => true),
    ]);
    expect(remote.requests.length, 1);
    expect(cache.open('A').entries.length, 1);
  });
  test(
    'ended session submits nothing and cannot persist B into A queue',
    () async {
      capture.pending = true;
      await sync.synchronize('A', () => false);
      expect(remote.requests, isEmpty);
      await sync.synchronize('A', () => true);
      expect(() => cache.open('B'), throwsStateError);
    },
  );
}
