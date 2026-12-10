import 'app_style.dart';

/// Where the user's [AppStyle] is kept between launches. [ThemeProvider] is
/// its only caller; the App Shell supplies the implementation (device-local
/// storage, never synced).
abstract interface class AppStyleStore {
  /// The saved style; [AppStyle.standard] when the user never chose one.
  AppStyle read();

  /// Saves [style].
  Future<void> write(AppStyle style);
}
