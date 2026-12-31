import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:injectable/injectable.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'account_cleanup_diagnostics.dart';
import 'account_cleanup_stage.dart';

/// Durable cleanup checkpoint. Every step is idempotent after process death.
@lazySingleton
class FirestoreCacheLifecycle {
  FirestoreCacheLifecycle(this._preferences, this.diagnostics)
    : _client = (() => FirebaseFirestore.instance);
  FirestoreCacheLifecycle.withClient(
    this._preferences,
    this._client,
    this.diagnostics,
  );

  static const _pendingKey = 'firestore_cache_cleanup_pending';
  static const _accountKey = 'account_cleanup_pending';
  final SharedPreferences _preferences;
  final FirebaseFirestore Function() _client;
  final AccountCleanupDiagnostics diagnostics;
  final stage = ValueNotifier(AccountCleanupStage.idle);
  Future<void>? _cleanup;
  bool _hasCleanPersistence = false;
  Stopwatch? _accountWatch;

  /// Any native access invalidates the proof from the last completed cleanup.
  FirebaseFirestore get client {
    if (hasBlocked) throw StateError('Cache cleanup required');
    _hasCleanPersistence = false;
    return _client();
  }

  bool get hasPendingAccountCleanup =>
      _preferences.getBool(_accountKey) ?? false;
  bool get hasBlocked =>
      _cleanup != null ||
      hasPendingAccountCleanup ||
      (_preferences.getBool(_pendingKey) ?? false);

  Future<void> beginAccountCleanup() async {
    final trigger = stage.value == AccountCleanupStage.failed
        ? 'retry'
        : hasBlocked
        ? 'recovery'
        : 'new';
    diagnostics.event(
      'account started trigger=$trigger account_pending=$hasPendingAccountCleanup sdk_pending=${_preferences.getBool(_pendingKey) ?? false}',
    );
    if (trigger == 'recovery') diagnostics.interrupted();
    _accountWatch = Stopwatch()..start();
    stage.value = AccountCleanupStage.saving;
    try {
      await diagnostics.runStep('account_checkpoint_save', () async {
        if (!await _preferences.setBool(_accountKey, true)) {
          throw StateError('Cannot persist account cleanup state');
        }
      });
      stage.value = AccountCleanupStage.localData;
    } catch (_) {
      stage.value = AccountCleanupStage.failed;
      rethrow;
    }
  }

  Future<void> completeAccountCleanup() async {
    await diagnostics.runStep('account_checkpoint_remove', () async {
      if (!await _preferences.remove(_accountKey)) {
        throw StateError('Cannot complete account cleanup state');
      }
    });
    diagnostics.event(
      'account completed elapsed_ms=${_accountWatch?.elapsedMilliseconds ?? 0}',
    );
    _accountWatch?.stop();
    stage.value = AccountCleanupStage.idle;
  }

  Future<void> recover() => hasBlocked ? clear() : Future.value();
  Future<void> clear() {
    if (_cleanup != null) {
      diagnostics.event('native coalesced');
      return _cleanup!;
    }
    if (_hasCleanPersistence && !(_preferences.getBool(_pendingKey) ?? false)) {
      diagnostics.event('native clean_proof_reused');
      return Future.value();
    }
    return _cleanup = Future<void>.microtask(
      _clear,
    ).whenComplete(() => _cleanup = null);
  }

  Future<void> _clear() async {
    // Routine adoption remains silent in the UI; diagnostics run in all modes.
    final hasVisibleProgress =
        hasPendingAccountCleanup ||
        (_preferences.getBool(_pendingKey) ?? false);
    diagnostics.event(
      'native started sdk_pending=${_preferences.getBool(_pendingKey) ?? false}',
    );
    if (!hasPendingAccountCleanup && hasVisibleProgress)
      diagnostics.interrupted();
    try {
      if (hasVisibleProgress) stage.value = AccountCleanupStage.saving;
      await diagnostics.runStep('sdk_checkpoint_save', () async {
        if (!await _preferences.setBool(_pendingKey, true)) {
          throw StateError('Cannot persist Firestore cleanup state');
        }
      });
      if (hasVisibleProgress) stage.value = AccountCleanupStage.stopping;
      late FirebaseFirestore client;
      await diagnostics.runStep('terminate', () async {
        client = _client();
        await client.terminate();
      });
      if (hasVisibleProgress) stage.value = AccountCleanupStage.persistence;
      await diagnostics.runStep('clear_persistence', client.clearPersistence);
      await diagnostics.runStep('sdk_checkpoint_remove', () async {
        if (!await _preferences.remove(_pendingKey)) {
          throw StateError('Cannot complete Firestore cleanup state');
        }
      });
      _hasCleanPersistence = true;
      diagnostics.event('native completed');
      if (!hasPendingAccountCleanup) stage.value = AccountCleanupStage.idle;
    } catch (_) {
      stage.value = AccountCleanupStage.failed;
      rethrow;
    }
  }
}
