import 'dart:convert';
import 'dart:math';

import 'financial_command_entry.dart';

/// Serialized by its owner; persistence completes before any request is sent.
class FinancialCommandOutbox {
  FinancialCommandOutbox({
    required String? encoded,
    required this.ownerId,
    required Future<void> Function(String) persist,
  }) : _persist = persist {
    if (encoded == null) return;
    final data = Map<String, dynamic>.from(jsonDecode(encoded) as Map);
    if (data['ownerId'] != ownerId) throw StateError('Command owner mismatch');
    revision = data['revision'] as int?;
    state = data['state'] == null
        ? null
        : Map<String, dynamic>.from(data['state'] as Map);
    _entries.addAll(
      (data['entries'] as List).map(
        (value) => FinancialCommandEntry.fromJson(
          Map<String, dynamic>.from(value as Map),
        ),
      ),
    );
  }

  final String ownerId;
  final Future<void> Function(String) _persist;
  final List<FinancialCommandEntry> _entries = [];
  int? revision;
  Map<String, dynamic>? state;

  List<FinancialCommandEntry> get entries => List.unmodifiable(_entries);
  bool get hasPending => _entries.any((entry) => entry.hasPending);
  bool get hasRejected => _entries.any((entry) => entry.hasRejected);

  Future<void> adopt(Map<String, dynamic> remoteState) async {
    if (hasPending || hasRejected) {
      throw StateError(
        'Resolve queued proposals before adopting a new revision',
      );
    }
    final oldRevision = revision;
    final oldState = state;
    revision = remoteState['revision'] as int;
    state = Map.of(remoteState);
    try {
      await save();
    } catch (_) {
      revision = oldRevision;
      state = oldState;
      rethrow;
    }
  }

  Future<FinancialCommandEntry> enqueue(
    Map<String, dynamic> operation, {
    String? operationId,
    Map<String, dynamic> proposal = const {},
  }) async {
    if (revision == null || hasRejected) {
      throw StateError('Confirmed ledger required before queuing');
    }
    final id = operationId ?? _newId();
    final encodedOperation = jsonEncode(operation);
    for (final entry in _entries) {
      if (entry.id != id) continue;
      if (jsonEncode(entry.request['operation']) != encodedOperation) {
        throw StateError('Operation identity reused with different content');
      }
      return entry;
    }
    final entry = FinancialCommandEntry(
      id: id,
      proposal: Map<String, dynamic>.from(
        jsonDecode(jsonEncode(proposal)) as Map,
      ),
      request: {
        'schemaVersion': 1,
        'expectedRevision':
            revision! + _entries.where((entry) => entry.hasPending).length,
        'operation': jsonDecode(encodedOperation),
      },
    );
    _entries.add(entry);
    try {
      await save();
    } catch (_) {
      _entries.removeLast();
      rethrow;
    }
    return entry;
  }

  Future<void> complete(String id, Map<String, dynamic> result) async {
    final index = _entries.indexWhere((entry) => entry.id == id);
    if (index < 0) throw StateError('Unknown operation');
    final before = _entries[index];
    final oldRevision = revision;
    _entries[index] = before.complete(Map.of(result));
    if (result['status'] == 'accepted') {
      final acceptedRevision = result['revision'] as int;
      if (acceptedRevision != (before.request['expectedRevision'] as int) + 1) {
        _entries[index] = before;
        throw StateError('Unexpected accepted revision');
      }
      revision = acceptedRevision;
    } else if (result['status'] != 'rejected') {
      _entries[index] = before;
      throw StateError('Unknown command result');
    }
    try {
      await save();
    } catch (_) {
      _entries[index] = before;
      revision = oldRevision;
      rethrow;
    }
  }

  /// Caller first applies accepted server data durably.
  Future<void> acknowledgeAccepted(String id) async {
    final index = _entries.indexWhere(
      (entry) => entry.id == id && entry.hasAccepted,
    );
    if (index < 0) throw StateError('Accepted operation required');
    final before = _entries.removeAt(index);
    try {
      await save();
    } catch (_) {
      _entries.insert(index, before);
      rethrow;
    }
  }

  /// A rejected proposal is removed only after an explicit user resolution.
  Future<void> dismissRejected(String id) async {
    final index = _entries.indexWhere(
      (entry) => entry.id == id && entry.hasRejected,
    );
    if (index < 0) throw StateError('Rejected operation required');
    final before = _entries.removeAt(index);
    try {
      await save();
    } catch (_) {
      _entries.insert(index, before);
      rethrow;
    }
  }

  Future<void> save() => _persist(
    jsonEncode({
      'ownerId': ownerId,
      'revision': revision,
      'state': state,
      'entries': _entries.map((entry) => entry.toJson()).toList(),
    }),
  );

  static String _newId() {
    final random = Random.secure();
    return List.generate(
      16,
      (_) => random.nextInt(256).toRadixString(16).padLeft(2, '0'),
    ).join();
  }
}
