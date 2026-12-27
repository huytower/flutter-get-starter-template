import 'dart:async';
import 'dart:io';

import 'package:app_config/export_app_config.dart';
import 'package:flutter/material.dart';
import 'package:hive_ce/hive_ce.dart';
import 'package:mobile_flutter_template/core/di/hive_registrar.dart';
import 'package:path_provider/path_provider.dart';
import 'package:theme/export_theme.dart';

import 'storage_qa_fixture.dart';

/// QA only. No Firebase, auth, synchronization, or production app launch.
void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(MaterialApp(theme: createLightTheme(), home: const StorageQaPage()));
}

class StorageQaPage extends StatefulWidget {
  const StorageQaPage({super.key});

  @override
  State<StorageQaPage> createState() => _StorageQaPageState();
}

class _StorageQaPageState extends State<StorageQaPage> {
  static const _count = int.fromEnvironment(
    'STORAGE_QA_COUNT',
    defaultValue: 8,
  );
  static const _owner = String.fromEnvironment(
    'STORAGE_QA_OWNER',
    defaultValue: 'guest',
  );
  static const _point = String.fromEnvironment(
    'STORAGE_QA_CHECKPOINT',
    defaultValue: 'beforeCommit',
  );
  late final StorageQaFixture _fixture = StorageQaFixture(
    owner: _owner,
    transactionCount: _count,
  );
  Directory? _directory;
  Completer<void>? _pause;
  bool _hasBusy = false;
  bool _hasPaused = false;
  bool _hasInjected = false;
  String _status = 'Synthetic QA only. Use a dedicated test installation.';

  Future<void> _prepare() async {
    if (_directory != null) return;
    if (!HiveMigrationCheckpoint.values.any((point) => point.name == _point)) {
      throw ArgumentError('Unknown QA checkpoint');
    }
    final directory = await getApplicationDocumentsDirectory();
    Hive.init(directory.path);
    await HiveRegistrar.registerAll();
    _directory = directory;
  }

  Future<void> _observe(HiveMigrationEvent event) async {
    if (_hasPaused || event.checkpoint.name != _point) return;
    _hasPaused = true;
    final pause = Completer<void>();
    _pause = pause;
    setState(
      () => _status =
          'PAUSED: ${event.checkpoint.name} / ${event.boxName ?? 'all boxes'}. '
          'Continue, inject a simulated failure, or stop/reboot the test device.',
    );
    await pause.future;
    if (_hasInjected) {
      throw const FileSystemException(
        'Synthetic no-space fault',
        '',
        OSError('', 28),
      );
    }
  }

  Future<void> _perform(Future<void> Function() operation) async {
    if (_hasBusy) return;
    setState(() => _hasBusy = true);
    try {
      await _prepare();
      await operation();
    } catch (error) {
      // Deliberately show a safe type/code only; never dump keys or user files.
      final code = error is HiveEncryptionRecoveryException
          ? error.kind.name
          : error.runtimeType.toString();
      if (mounted)
        setState(() => _status = 'BLOCKED: $code. Files retained; no reset.');
    } finally {
      await Hive.close();
      _pause = null;
      if (mounted) setState(() => _hasBusy = false);
    }
  }

  Future<void> _migrate({bool hasLaterWrite = false}) async {
    final bootstrap = HiveStorageBootstrap(
      prepare: () async {},
      migrate: () => HiveEncryptionMigration.ensureMigrated(
        directory: _directory!,
        keyStore: SecureHiveKeyStore(),
        observer: _observe,
      ),
      open: () => _fixture.verify(hasLaterWrite: hasLaterWrite),
      close: Hive.close,
    );
    await bootstrap.initialize();
    if (mounted)
      setState(
        () => _status =
            'PASS: complete adapter oracle. '
            'Restart and verify again; this is local QA, not native release acceptance.',
      );
  }

  void _resume({bool hasFault = false}) {
    final pause = _pause;
    if (pause == null || pause.isCompleted) return;
    _hasInjected = hasFault;
    pause.complete();
    setState(() => _status = 'Resuming storage…');
  }

  @override
  void dispose() {
    if (_pause case final pause? when !pause.isCompleted) pause.complete();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Storage QA — separate entry point')),
    body: SafeArea(
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const Text(
            'Owner: $_owner | transactions: $_count | checkpoint: $_point',
          ),
          Text(_status),
          FilledButton(
            onPressed: _hasBusy
                ? null
                : () => unawaited(
                    _perform(() async {
                      await _fixture.seed(_directory!);
                      if (mounted)
                        setState(
                          () => _status =
                              'Legacy synthetic fixture seeded. Run migration next.',
                        );
                    }),
                  ),
            child: const Text('Seed EMPTY installation only'),
          ),
          FilledButton(
            onPressed: _hasBusy
                ? null
                : () => unawaited(_perform(() => _migrate())),
            child: const Text('Migrate / recover and verify'),
          ),
          FilledButton(
            onPressed: _pause == null ? null : () => _resume(),
            child: const Text('Continue checkpoint'),
          ),
          OutlinedButton(
            onPressed: _pause == null ? null : () => _resume(hasFault: true),
            child: const Text('Inject simulated no-space failure'),
          ),
          OutlinedButton(
            onPressed: _hasBusy
                ? null
                : () => unawaited(
                    _perform(() async {
                      await HiveEncryptionMigration.ensureMigrated(
                        directory: _directory!,
                        keyStore: SecureHiveKeyStore(),
                      );
                      await _fixture.verify();
                      await _fixture.writeLater();
                      if (mounted)
                        setState(
                          () => _status =
                              'Later write flushed. Restart this same artifact, then verify the later write.',
                        );
                    }),
                  ),
            child: const Text('Verify then append post-migration record'),
          ),
          OutlinedButton(
            onPressed: _hasBusy
                ? null
                : () =>
                      unawaited(_perform(() => _migrate(hasLaterWrite: true))),
            child: const Text('Recover and verify including later write'),
          ),
        ],
      ),
    ),
  );
}
