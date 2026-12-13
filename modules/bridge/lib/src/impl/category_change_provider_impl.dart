import 'package:domain_features/core/contracts/category_change_provider.dart';
import 'package:domain_features/features/category/presentation/get_x/category_settings_controller.dart';
import 'package:get/get.dart';
import 'package:injectable/injectable.dart';

@LazySingleton(as: CategoryChangeProvider)
class CategoryChangeProviderImpl implements CategoryChangeProvider {
  final Map<void Function(), Worker> _workers = {};

  @override
  void addChangeListener(void Function() listener) {
    _workers[listener] = ever<int>(
      CategorySettingsController.onCategoriesChanged,
      (_) => listener(),
    );
  }

  @override
  void removeChangeListener(void Function() listener) {
    _workers.remove(listener)?.dispose();
  }
}
