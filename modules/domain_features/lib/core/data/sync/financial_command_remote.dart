import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:injectable/injectable.dart';

import 'firestore_cache_lifecycle.dart';

/// Firestore is only the command mailbox. Ledger writes belong to the backend.
@lazySingleton
class FinancialCommandRemote {
  FinancialCommandRemote(this._cache) : _override = null;

  FinancialCommandRemote.withFirestore(FirebaseFirestore firestore)
    : _override = firestore,
      _cache = null;

  final FirestoreCacheLifecycle? _cache;
  final FirebaseFirestore? _override;

  FirebaseFirestore get _firestore {
    if (_cache?.hasBlocked ?? false) throw StateError('Cache cleanup required');
    return _override ?? FirebaseFirestore.instance;
  }

  DocumentReference<Map<String, dynamic>> _root(String userId) =>
      _firestore.collection('users').doc(userId);

  Future<Map<String, dynamic>?> state(String userId) async {
    final snapshot = await _root(userId)
        .collection('financialState')
        .doc('ledger')
        .get(const GetOptions(source: Source.server));
    return snapshot.data();
  }

  Future<Map<String, dynamic>?> submit({
    required String userId,
    required String operationId,
    required Map<String, dynamic> request,
    required bool Function() hasCurrentSession,
  }) async {
    final ref = _root(userId).collection('financialCommands').doc(operationId);
    return _firestore.runTransaction((transaction) async {
      final snapshot = await transaction.get(ref);
      if (!hasCurrentSession()) throw StateError('Session ended');
      if (!snapshot.exists) {
        transaction.set(ref, {'request': request});
        return null;
      }
      final data = snapshot.data()!;
      if (_canonical(data['request']) != _canonical(request)) {
        throw StateError('Operation identity reused with different content');
      }
      return data['result'] == null
          ? null
          : Map<String, dynamic>.from(data['result'] as Map);
    });
  }

  Stream<void> results(String userId) => _root(userId)
      .collection('financialCommands')
      .orderBy('completedAt', descending: true)
      .limit(1)
      .snapshots()
      .where((snapshot) => snapshot.docs.isNotEmpty)
      .map<void>((_) {});

  /// Re-read the shared revision around the collections; never adopt a torn pull.
  Future<Map<String, dynamic>> snapshot(
    String userId,
    bool Function() hasCurrentSession,
  ) async {
    for (var attempt = 0; attempt < 3; attempt++) {
      final before = await state(userId);
      if (before == null || before['protocol'] != 1) {
        throw StateError('Confirmed ledger unavailable');
      }
      final collections = <String, dynamic>{};
      for (final name in [
        'wallets',
        'transactions',
        'loans',
        'reconciliations',
        'budgets',
        'categories',
        'profile',
      ]) {
        if (!hasCurrentSession()) throw StateError('Session ended');
        final snapshot = await _root(
          userId,
        ).collection(name).get(const GetOptions(source: Source.server));
        collections[name] = {
          for (final document in snapshot.docs)
            document.id: {
              ...document.data()..remove('syncedAt'),
              'localId': document.id,
              'remoteId': document.id,
            },
        };
      }
      final after = await state(userId);
      if (!hasCurrentSession()) throw StateError('Session ended');
      if (after?['revision'] == before['revision'] &&
          after?['status'] == 'active') {
        return {'state': after, ...collections};
      }
    }
    throw StateError('Ledger changed during pull');
  }

  static String _canonical(Object? value) {
    if (value is Map) {
      final keys = value.keys.map((key) => key.toString()).toList()..sort();
      return '{${keys.map((key) => '${jsonEncode(key)}:${_canonical(value[key])}').join(',')}}';
    }
    if (value is List) return '[${value.map(_canonical).join(',')}]';
    return jsonEncode(value);
  }
}
