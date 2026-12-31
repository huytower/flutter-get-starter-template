import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:injectable/injectable.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'account_cleanup_stage.dart';

/// Durable cleanup checkpoint. Every step is idempotent after process death.
@lazySingleton
class FirestoreCacheLifecycle {
  FirestoreCacheLifecycle(this._preferences)
    : _client = (() => FirebaseFirestore.instance);
  FirestoreCacheLifecycle.withClient(this._preferences, this._client);

  static const _pendingKey = 'firestore_cache_cleanup_pending';
  static const _accountKey = 'account_cleanup_pending';
  final SharedPreferences _preferences;
  final FirebaseFirestore Function() _client;
  final stage = ValueNotifier(AccountCleanupStage.idle);
  Future<void>? _cleanup;
  bool _hasCleanPersistence = false;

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
    stage.value = AccountCleanupStage.saving;
    if (!await _preferences.setBool(_accountKey, true)) {
      stage.value = AccountCleanupStage.failed;
      throw StateError('Cannot persist account cleanup state');
    }
    stage.value = AccountCleanupStage.localData;
  }

  Future<void> completeAccountCleanup() async {
    if (!await _preferences.remove(_accountKey)) {
      throw StateError('Cannot complete account cleanup state');
    }
    stage.value = AccountCleanupStage.idle;
  }

  Future<void> recover() => hasBlocked ? clear() : Future.value();
  Future<void> clear() {
    if (_cleanup != null) return _cleanup!;
    if (_hasCleanPersistence && !(_preferences.getBool(_pendingKey) ?? false)) {
      return Future.value();
    }
    return _cleanup = Future<void>.microtask(
      _clear,
    ).whenComplete(() => _cleanup = null);
  }

  Future<void> _clear() async {
    // Routine account adoption is silent; logout and interrupted cleanup explain the wait.
    final hasVisibleProgress =
        hasPendingAccountCleanup ||
        (_preferences.getBool(_pendingKey) ?? false);
    try {
      if (hasVisibleProgress) stage.value = AccountCleanupStage.saving;
      if (!await _preferences.setBool(_pendingKey, true)) {
        throw StateError('Cannot persist Firestore cleanup state');
      }
      final client = _client();
      if (hasVisibleProgress) stage.value = AccountCleanupStage.stopping;
      await client.terminate();
      if (hasVisibleProgress) stage.value = AccountCleanupStage.persistence;
      await client.clearPersistence();
      if (!await _preferences.remove(_pendingKey)) {
        throw StateError('Cannot complete Firestore cleanup state');
      }
      _hasCleanPersistence = true;
      if (!hasPendingAccountCleanup) stage.value = AccountCleanupStage.idle;
    } catch (_) {
      stage.value = AccountCleanupStage.failed;
      rethrow;
    }
  }
}
