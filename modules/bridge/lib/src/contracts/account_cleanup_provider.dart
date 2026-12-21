import 'package:flutter/widgets.dart';

/// Wraps the shell with account cleanup recovery and progress feedback.
abstract interface class AccountCleanupProvider {
  Widget wrap(Widget child);
}
