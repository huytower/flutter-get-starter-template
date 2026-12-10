import 'package:injectable/injectable.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../domain/entities/profile_settings_group.dart';

/// Remembers on this device which profile settings groups are collapsed.
@lazySingleton
class ProfileGroupPreferenceDataSource {
  static const String _collapsedKey = 'profile_collapsed_groups';

  Future<Set<ProfileSettingsGroup>> collapsedGroups() async {
    final prefs = await SharedPreferences.getInstance();
    final names = prefs.getStringList(_collapsedKey) ?? const <String>[];
    // A name that no longer exists (another app version) is ignored.
    return {
      for (final group in ProfileSettingsGroup.values)
        if (names.contains(group.name)) group,
    };
  }

  Future<void> saveCollapsedGroups(Set<ProfileSettingsGroup> groups) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(_collapsedKey, [
      for (final group in groups) group.name,
    ]);
  }
}
