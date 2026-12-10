import 'package:flutter/foundation.dart';

import 'main_tab.dart';

/// Lets the app ask the navigation shell to show a tab. The shell listens to
/// [requestedTab], switches, then calls [markShown].
///
/// ```dart
/// getIt<MainTabContract>().request(MainTab.entry);
/// ```
abstract interface class MainTabContract {
  /// The tab asked for; null once the shell has shown it.
  ValueListenable<MainTab?> get requestedTab;

  void request(MainTab tab);

  void markShown();
}
