import 'package:flutter/foundation.dart';

/// Lets a feature keep the main navigation bar off screen while it works
/// (a voice dictation or its parsing), and bring it back afterwards;
/// implemented by the App orchestrator (`modules/bridge`), read by the shell.
///
/// Several holders can ask at once (one per form); the bar comes back once
/// every one of them has released.
///
/// ```dart
/// bar.holdHidden(this);
/// // ... when the work ends:
/// bar.release(this);
/// ```
abstract interface class NavigationBarVisibilityProvider {
  /// True while at least one holder wants the bar hidden.
  ValueListenable<bool> get hasHeldHidden;

  void holdHidden(Object holder);

  void release(Object holder);
}
