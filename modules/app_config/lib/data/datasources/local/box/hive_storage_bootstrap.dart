import 'hive_encryption_recovery_exception.dart';
import 'prj_hive_opener.dart';

/// Serializes storage retries without reinitializing adapters or app services.
class HiveStorageBootstrap {
  HiveStorageBootstrap({
    required Future<void> Function() prepare,
    required Future<void> Function() migrate,
    required Future<void> Function() open,
    required Future<void> Function() close,
  }) : _prepare = prepare,
       _migrate = migrate,
       _open = open,
       _close = close;

  final Future<void> Function() _prepare;
  final Future<void> Function() _migrate;
  final Future<void> Function() _open;
  final Future<void> Function() _close;
  Future<void>? _running;
  bool _hasPrepared = false;
  bool _hasAttempted = false;
  bool _hasReady = false;

  Future<void> initialize() {
    if (_hasReady) return Future.value();
    return _running ??= _initialize();
  }

  /// Waits for all parallel branches. An infrastructure failure takes priority:
  /// a storage retry must not launch an app with unfinished Firebase/DI.
  Future<void> initializeAlongside(Iterable<Future<void>> services) async {
    HiveEncryptionRecoveryException? storageFailure;
    await Future.wait([
      Future.wait(services).catchError((Object error) {
        throw StateError('Application services could not initialize');
      }),
      initialize().catchError((Object error) {
        storageFailure = HiveEncryptionRecoveryException.from(error);
      }),
    ]);
    if (storageFailure != null) throw storageFailure!;
  }

  Future<void> _initialize() async {
    try {
      if (!_hasPrepared) {
        await _prepare();
        _hasPrepared = true;
      }
      if (_hasAttempted) await _close();
      _hasAttempted = true;
      await _migrate();
      await _open();
      _hasReady = true;
    } catch (error) {
      final failure = HiveEncryptionRecoveryException.from(error);
      PrjHiveOpener.failClosed(failure);
      try {
        await _close();
      } catch (_) {
        // Keep the original failure. A subsequent retry closes again before migration.
      }
      throw failure;
    } finally {
      _running = null;
    }
  }
}
