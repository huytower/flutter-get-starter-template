import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:domain_features/core/data/sync/firestore_cache_lifecycle.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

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
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    preferences = await SharedPreferences.getInstance();
    client = _Client();
    lifecycle = FirestoreCacheLifecycle.withClient(preferences, () => client);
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
      );
      expect(restarted.hasBlocked, isTrue);
      client.hasFailure = false;
      await restarted.recover();
      expect(client.events, ['terminate', 'clear', 'terminate', 'clear']);
      expect(restarted.hasBlocked, isFalse);
    },
  );
}
