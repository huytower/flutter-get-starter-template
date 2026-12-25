import 'dart:io';

import 'package:app_config/export_app_config.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce/hive_ce.dart';

void main() {
  late Directory directory;
  late InMemoryHiveKeyStore keys;
  setUp(() async {
    directory = await Directory.systemTemp.createTemp('hive_checkpoint_');
    Hive.init(directory.path);
    keys = InMemoryHiveKeyStore();
    PrjHiveOpener.resetForTesting();
    for (final name in ['wallet', 'application']) {
      final box = await Hive.openBox<String>(name);
      await box.put('record', 'original-$name');
      await box.close();
    }
  });
  tearDown(() async {
    await Hive.close();
    PrjHiveOpener.resetForTesting();
    await directory.delete(recursive: true);
  });
  Future<void> migrate([HiveMigrationObserver? observer]) =>
      HiveEncryptionMigration.ensureMigrated(
        directory: directory,
        keyStore: keys,
        boxNames: ['wallet', 'application'],
        observer: observer,
      );

  for (final checkpoint in HiveMigrationCheckpoint.values) {
    test('recovers after interruption at ${checkpoint.name}', () async {
      var hasInterrupted = false;
      await expectLater(
        migrate((event) async {
          if (!hasInterrupted && event.checkpoint == checkpoint) {
            hasInterrupted = true;
            throw const FileSystemException('QA interruption');
          }
        }),
        throwsA(isA<HiveEncryptionRecoveryException>()),
      );
      expect(hasInterrupted, isTrue);
      await Hive.close();
      PrjHiveOpener.resetForTesting();
      await migrate();
      for (final name in ['wallet', 'application']) {
        final box = await PrjHiveOpener.openBox<String>(name);
        expect(box.get('record'), 'original-$name');
      }
      final box = Hive.box<String>('wallet');
      await box.put('later', 'new write');
      await Hive.close();
      await migrate();
      expect(
        (await PrjHiveOpener.openBox<String>('wallet')).get('later'),
        'new write',
      );
      expect(
        directory.listSync().whereType<File>().any(
          (file) => file.path.endsWith('.plain.bak'),
        ),
        isFalse,
      );
    });
  }

  test(
    'post-commit no-space failure preserves files and retries forward',
    () async {
      await expectLater(
        migrate((event) async {
          if (event.checkpoint == HiveMigrationCheckpoint.originalRenamed) {
            throw const FileSystemException('full', '', OSError('full', 28));
          }
        }),
        throwsA(
          isA<HiveEncryptionRecoveryException>().having(
            (error) => error.kind,
            'kind',
            HiveStorageFailureKind.noSpace,
          ),
        ),
      );
      expect(
        File('${directory.path}/wallet.hive.plain.bak').existsSync(),
        isTrue,
      );
      expect(
        File('${directory.path}/wallet__enc_tmp.hive').existsSync(),
        isTrue,
      );
      await migrate();
      expect(
        (await PrjHiveOpener.openBox<String>('wallet')).get('record'),
        'original-wallet',
      );
    },
  );
}
