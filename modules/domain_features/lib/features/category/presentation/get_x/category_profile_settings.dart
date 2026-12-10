import 'package:get/get.dart';
import 'package:injectable/injectable.dart';

import '../../../profile/domain/entities/profile_settings_entity.dart';
import '../../../profile/domain/usecases/get_profile_settings_usecase.dart';
import '../../../profile/domain/usecases/update_profile_settings_usecase.dart';

/// The profile settings the category screen reads (birth year, whether the
/// user already customized the list) and the one write it makes.
@injectable
class CategoryProfileSettings {
  CategoryProfileSettings(this._get, this._update);

  final GetProfileSettingsUseCase _get;
  final UpdateProfileSettingsUseCase _update;

  final Rx<ProfileSettingsEntity> settings = const ProfileSettingsEntity().obs;

  Future<void> load() async => settings.value = await _get();

  /// Records that the user changed the default categories; once only.
  Future<void> markCustomized() async {
    if (settings.value.hasCustomizedCategories) return;
    final updated = settings.value.copyWith(hasCustomizedCategories: true);
    settings.value = updated;
    await _update(updated);
  }
}
