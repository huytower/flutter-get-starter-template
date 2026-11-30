import 'dart:async';

import 'package:catcher_2/catcher_2.dart';
import 'package:get/get.dart';
import 'package:injectable/injectable.dart';

import '../../data/datasources/local/profile_group_preference_datasource.dart';
import '../../domain/entities/profile_settings_group.dart';

/// Which settings groups of the profile page are collapsed. All are open until
/// the user collapses one.
@injectable
class ProfileGroupsController extends GetxController {
  ProfileGroupsController(this._preferences);

  final ProfileGroupPreferenceDataSource _preferences;

  final RxSet<ProfileSettingsGroup> collapsed = <ProfileSettingsGroup>{}.obs;

  /// The page shows the groups only once the saved choice is read, so a
  /// collapsed group never flashes open.
  final RxBool hasLoaded = false.obs;

  @override
  void onInit() {
    super.onInit();
    unawaited(_load());
  }

  Future<void> _load() async {
    try {
      collapsed.addAll(await _preferences.collapsedGroups());
    } catch (e) {
      Catcher2.reportCheckedError(e, StackTrace.current);
    } finally {
      hasLoaded.value = true;
    }
  }

  bool hasCollapsed(ProfileSettingsGroup group) => collapsed.contains(group);

  Future<void> toggle(ProfileSettingsGroup group) async {
    if (!collapsed.remove(group)) collapsed.add(group);
    await _preferences.saveCollapsedGroups({...collapsed});
  }
}
