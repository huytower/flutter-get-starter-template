import 'package:injectable/injectable.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Remembers, per account and collection, how far the last pull got, so the
/// next one asks Firestore only for what changed since.
///
/// The cursor is a **server** time (the newest `syncedAt` seen), so a phone
/// with a wrong clock cannot skip changes. A full pull is forced when there is
/// no cursor, and again every [fullPullEvery], as a safety net for any
/// document an incremental query could miss.
@lazySingleton
class SyncCursorStore {
  static const String _prefix = 'sync_cursor';
  static const Duration fullPullEvery = Duration(days: 7);

  String _cursorKey(String userId, String collection) =>
      '$_prefix.$userId.$collection.cursor';
  String _fullKey(String userId, String collection) =>
      '$_prefix.$userId.$collection.full';

  /// The cursor to query from, or null when a full pull is due.
  Future<DateTime?> read(
    String userId,
    String collection, {
    DateTime? now,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    final cursor = prefs.getInt(_cursorKey(userId, collection));
    final fullAt = prefs.getInt(_fullKey(userId, collection));
    if (cursor == null || fullAt == null) return null;
    final age = (now ?? DateTime.now()).difference(
      DateTime.fromMillisecondsSinceEpoch(fullAt),
    );
    if (age > fullPullEvery) return null;
    return DateTime.fromMillisecondsSinceEpoch(cursor, isUtc: true);
  }

  /// Saves [cursor] after a pull merged. A [wasFull] pull restarts the
  /// weekly full-pull clock.
  Future<void> write(
    String userId,
    String collection,
    DateTime cursor, {
    required bool wasFull,
    DateTime? now,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(
      _cursorKey(userId, collection),
      cursor.millisecondsSinceEpoch,
    );
    if (wasFull || prefs.getInt(_fullKey(userId, collection)) == null) {
      await prefs.setInt(
        _fullKey(userId, collection),
        (now ?? DateTime.now()).millisecondsSinceEpoch,
      );
    }
  }

  /// Forgets every cursor (logout, account switch, cache wipe): the next pull
  /// of each collection is a full one.
  Future<void> clear() async {
    final prefs = await SharedPreferences.getInstance();
    for (final key in prefs.getKeys().where((k) => k.startsWith(_prefix))) {
      await prefs.remove(key);
    }
  }
}
