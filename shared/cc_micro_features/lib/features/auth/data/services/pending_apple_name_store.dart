import 'package:injectable/injectable.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Keeps the name Apple hands over on the first authorization until it has
/// reached the account (Apple never sends it again).
@lazySingleton
class PendingAppleNameStore {
  /// Apple's stable per-app user id of the last credential. The kept name is
  /// stored under it, so a name can never be applied to a different Apple ID
  /// signing in on the same device.
  String? lastAppleUserId;

  String? get _key {
    final id = lastAppleUserId;
    return (id == null || id.isEmpty) ? null : 'auth_pending_apple_name_$id';
  }

  Future<String?> read() async {
    final key = _key;
    if (key == null) return null;
    try {
      final prefs = await SharedPreferences.getInstance();
      final name = prefs.getString(key)?.trim();
      return (name == null || name.isEmpty) ? null : name;
    } catch (_) {
      return null;
    }
  }

  Future<void> save(String name) async {
    final key = _key;
    if (key == null) return;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(key, name);
    } catch (_) {}
  }

  Future<void> clear() async {
    final key = _key;
    if (key == null) return;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(key);
    } catch (_) {}
  }
}
