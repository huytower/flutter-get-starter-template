import 'dart:async';

import 'package:injectable/injectable.dart';

/// Keeps a compound local write invisible to background upload until complete.
@lazySingleton
class FinancialWriteBatch {
  Completer<void>? _finished;
  int _depth = 0;

  Future<void> get finished => _finished?.future ?? Future.value();

  Future<T> run<T>(Future<T> Function() write) async {
    if (_depth++ == 0) _finished = Completer<void>();
    try {
      return await write();
    } finally {
      if (--_depth == 0) {
        final finished = _finished!;
        _finished = null;
        finished.complete();
      }
    }
  }
}
