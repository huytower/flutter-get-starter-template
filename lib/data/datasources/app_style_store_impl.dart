import 'package:app_config/data/datasources/local/box/app_storage/prj_app_storage.dart';
import 'package:injectable/injectable.dart';
import 'package:theme/export_theme.dart';

/// Keeps the app style in the device's Hive app storage (field `appStyle`;
/// device-local, never synced).
@LazySingleton(as: AppStyleStore)
class AppStyleStoreImpl implements AppStyleStore {
  /// Read at call time: the storage box opens during boot, before the theme
  /// is first read.
  PrjAppStorage get _storage => PrjAppStorage.instance;

  @override
  AppStyle read() =>
      AppStyle.values.asNameMap()[_storage.appStyle] ?? AppStyle.standard;

  @override
  Future<void> write(AppStyle style) async {
    _storage.appStyle = style.name;
    await _storage.save();
  }
}
