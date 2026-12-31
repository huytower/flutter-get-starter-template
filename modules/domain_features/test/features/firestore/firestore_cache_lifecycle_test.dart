import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:domain_features/core/data/sync/account_cleanup_diagnostics.dart';
import 'package:domain_features/core/data/sync/account_cleanup_stage.dart';
import 'package:domain_features/core/data/sync/firestore_cache_lifecycle.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'recording_cleanup_reporter.dart';

// FirebaseFirestore is sealed by the vendor; this double exercises lifecycle ordering.
// ignore: subtype_of_sealed_class
class _Client implements FirebaseFirestore {
  final events = <String>[];
  Completer<void>? pause;
  bool hasFailure = false;
  @override
  Future<void> terminate() async {
    events.add('terminate');
    if (pause != null) await pause!.future;
  }

  @override
  Future<void> clearPersistence() async {
    events.add('clear');
    if (hasFailure) throw StateError('disk failure');
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  late SharedPreferences preferences;
  late _Client client;
  late FirestoreCacheLifecycle lifecycle;
  late RecordingCleanupReporter reporter;
  late AccountCleanupDiagnostics diagnostics;
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    preferences = await SharedPreferences.getInstance();
    client = _Client();
    reporter = RecordingCleanupReporter();
    diagnostics = AccountCleanupDiagnostics(reporter);
    lifecycle = FirestoreCacheLifecycle.withClient(
      preferences,
      () => client,
      diagnostics,
    );
  });

  test(
    'cleanup blocks access and coalesces callers until terminate then clear complete',
    () async {
      client.pause = Completer<void>();
      final first = lifecycle.clear();
      final second = lifecycle.clear();
      expect(identical(first, second), isTrue);
      expect(lifecycle.hasBlocked, isTrue);
      await Future<void>.delayed(Duration.zero);
      expect(client.events, ['terminate']);
      client.pause!.complete();
      await first;
      expect(client.events, ['terminate', 'clear']);
      expect(lifecycle.hasBlocked, isFalse);
    },
  );

  test('routine native isolation stays silent while blocking access', () async {
    final stages = <AccountCleanupStage>[];
    lifecycle.stage.addListener(() => stages.add(lifecycle.stage.value));
    client.pause = Completer<void>();
    final cleanup = lifecycle.clear();
    await Future<void>.delayed(Duration.zero);
    expect(lifecycle.hasBlocked, isTrue);
    expect(() => lifecycle.client, throwsStateError);
    expect(stages, isEmpty);
    client.pause!.complete();
    await cleanup;
    expect(client.events, ['terminate', 'clear']);
    expect(stages, isEmpty);
    expect(lifecycle.hasBlocked, isFalse);
  });

  test('logout still publishes cleanup progress through completion', () async {
    final stages = <AccountCleanupStage>[];
    lifecycle.stage.addListener(() => stages.add(lifecycle.stage.value));
    await lifecycle.beginAccountCleanup();
    await lifecycle.clear();
    await lifecycle.completeAccountCleanup();
    expect(stages, [
      AccountCleanupStage.saving,
      AccountCleanupStage.localData,
      AccountCleanupStage.saving,
      AccountCleanupStage.stopping,
      AccountCleanupStage.persistence,
      AccountCleanupStage.idle,
    ]);
  });

  test('interrupted native cleanup publishes recovery progress', () async {
    await preferences.setBool('firestore_cache_cleanup_pending', true);
    final stages = <AccountCleanupStage>[];
    lifecycle.stage.addListener(() => stages.add(lifecycle.stage.value));
    await lifecycle.recover();
    expect(reporter.errors.single.reason, 'account_cleanup.interrupted');
    expect(stages, [
      AccountCleanupStage.saving,
      AccountCleanupStage.stopping,
      AccountCleanupStage.persistence,
      AccountCleanupStage.idle,
    ]);
  });

  test(
    'native cleanup resolves one client and reports a failure only once',
    () async {
      var lookups = 0;
      final cache = FirestoreCacheLifecycle.withClient(preferences, () {
        lookups++;
        return client;
      }, diagnostics);
      client.hasFailure = true;
      await expectLater(cache.clear(), throwsStateError);
      expect(lookups, 1);
      expect(
        reporter.errors.single.reason,
        'account_cleanup.failed.clear_persistence',
      );
      expect(reporter.errors.single.stack, isNotNull);
      expect(cache.hasBlocked, isTrue);
    },
  );

  test('a clean native cache is reused until the next client access', () async {
    await lifecycle.clear();
    await lifecycle.clear();
    await lifecycle.beginAccountCleanup();
    await lifecycle.clear();
    await lifecycle.completeAccountCleanup();
    await lifecycle.clear();
    expect(client.events, ['terminate', 'clear']);
    expect(lifecycle.client, same(client));
    await lifecycle.clear();
    expect(client.events, ['terminate', 'clear', 'terminate', 'clear']);
  });

  test(
    'pending cleanup blocks native access and ignores a clean proof',
    () async {
      await lifecycle.clear();
      await preferences.setBool('firestore_cache_cleanup_pending', true);
      expect(() => lifecycle.client, throwsStateError);
      await lifecycle.recover();
      expect(client.events, ['terminate', 'clear', 'terminate', 'clear']);
    },
  );

  test(
    'failed cleanup survives lifecycle recreation and is retried before access',
    () async {
      client.hasFailure = true;
      await expectLater(lifecycle.clear(), throwsStateError);
      final restarted = FirestoreCacheLifecycle.withClient(
        preferences,
        () => client,
        diagnostics,
      );
      expect(restarted.hasBlocked, isTrue);
      client.hasFailure = false;
      await restarted.recover();
      expect(client.events, ['terminate', 'clear', 'terminate', 'clear']);
      expect(restarted.hasBlocked, isFalse);
    },
  );
}
