import 'dart:convert';
import 'dart:io';

import 'package:app_config/data/datasources/local/box/app_storage/prj_app_storage.dart';
import 'package:app_config/data/datasources/local/box/hive_encryption_migration.dart';
import 'package:app_config/data/datasources/local/box/hive_key_store.dart';
import 'package:app_config/data/datasources/local/box/hive_record_codec.dart';
import 'package:app_config/data/datasources/local/box/prj_hive_opener.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce/hive_ce.dart';

void main() {
  late Directory directory;
  late InMemoryHiveKeyStore keys;
  File file(String name) => File('${directory.path}/$name');
  Future<void> marker(String status, List<String> boxes) => file(
    HiveEncryptionMigration.stateFileName,
  ).writeAsString(jsonEncode({'version': 1, 'status': status, 'boxes': boxes}));
  Future<void> migrate({
    List<String> boxes = const ['wallet'],
    HiveRecordVerifier? verify,
  }) => HiveEncryptionMigration.ensureMigrated(
    directory: directory,
    keyStore: keys,
    boxNames: boxes,
    verifyRecord: verify,
  );
  Future<void> seed(String name, String value, {HiveCipher? cipher}) async {
    final box = await Hive.openBox<String>(name, encryptionCipher: cipher);
    await box.put('record', value);
    await box.close();
  }

  setUpAll(PrjAppStorage.registerAdapterOnly);
  setUp(() async {
    directory = await Directory.systemTemp.createTemp('hive_migration_');
    Hive.init(directory.path);
    keys = InMemoryHiveKeyStore();
    PrjHiveOpener.resetForTesting();
  });
  tearDown(() async {
    await Hive.close();
    PrjHiveOpener.resetForTesting();
    await directory.delete(recursive: true);
  });

  test(
    'fresh install creates a key and encrypted records without network',
    () async {
      await migrate();
      final box = await PrjHiveOpener.openBox<String>('wallet');
      await box.put('record', 'offline guest');
      await box.close();
      expect((await keys.readKey())!.length, 32);
      await migrate();
      expect(
        (await PrjHiveOpener.openBox<String>('wallet')).get('record'),
        'offline guest',
      );
    },
  );

  test(
    'copies bound application objects and all ownership/pending fields',
    () async {
      final original = PrjAppStorage(
        financialDataOwnerId: 'account-a',
        currencyCode: 'JPY',
        accountSettingsSyncedJson: '{"currencyCode":"JPY"}',
        pendingCloudDeletes: ['wallets/removed', 'transactions/deleted'],
        hasPaidVip: false,
        themeMode: 'dark',
        lastEntryWalletId: 'cash',
      );
      final expected = HiveRecordCodec.encode(original);
      final legacy = await Hive.openBox<PrjAppStorage>('application');
      await legacy.put('settings', original);
      await legacy.close(); // Boot registers adapters before opening any boxes.
      try {
        await migrate(boxes: ['application']);
      } on HiveEncryptionRecoveryException catch (error) {
        fail('Application migration failed: ${error.cause ?? error}');
      }
      final box = await PrjHiveOpener.openBox<PrjAppStorage>('application');
      final actual = box.get('settings')!;
      expect(identical(actual, original), isFalse);
      expect(HiveRecordCodec.matches(expected, actual), isTrue);
      expect(actual.financialDataOwnerId, 'account-a');
      expect(actual.pendingCloudDeletes, [
        'wallets/removed',
        'transactions/deleted',
      ]);
      expect(actual.box, same(box));
      expect(file('application.hive.plain.bak').existsSync(), isFalse);
      actual.currencyCode = 'USD';
      await actual.save();
      await box.close();
      await migrate(boxes: ['application']);
      expect(
        (await PrjHiveOpener.openBox<PrjAppStorage>(
          'application',
        )).get('settings')!.currencyCode,
        'USD',
      );
    },
  );

  test(
    'record comparison checks values rather than identical display strings',
    () {
      final before = PrjAppStorage(financialDataOwnerId: 'account-a');
      final after = PrjAppStorage(financialDataOwnerId: 'account-b');
      expect(before.toString(), after.toString());
      expect(
        HiveRecordCodec.matches(HiveRecordCodec.encode(before), after),
        isFalse,
      );
    },
  );

  test(
    'verification failure keeps plaintext and supports a later retry',
    () async {
      await seed('wallet', 'pending-entry');
      final original = await file('wallet.hive').readAsBytes();
      await expectLater(
        migrate(verify: (_, _, _, _) => false),
        throwsA(isA<HiveEncryptionRecoveryException>()),
      );
      expect(await file('wallet.hive').readAsBytes(), original);
      await expectLater(
        PrjHiveOpener.openBox<String>('wallet'),
        throwsA(isA<HiveEncryptionRecoveryException>()),
      );
      await migrate();
      expect(
        (await PrjHiveOpener.openBox<String>('wallet')).get('record'),
        'pending-entry',
      );
    },
  );

  test(
    'pre-commit restart discards temporary data and retains the original',
    () async {
      final key = HiveKeyStore.generateKey();
      keys = InMemoryHiveKeyStore(key);
      await seed('wallet', 'original');
      await seed('wallet__enc_tmp', 'incomplete', cipher: HiveAesCipher(key));
      await marker('preparing', ['wallet']);
      await migrate();
      expect(
        (await PrjHiveOpener.openBox<String>('wallet')).get('record'),
        'original',
      );
    },
  );

  test(
    'committed restart finishes a partially swapped group forward',
    () async {
      final key = HiveKeyStore.generateKey();
      keys = InMemoryHiveKeyStore(key);
      final cipher = HiveAesCipher(key);
      await seed('wallet', 'old-wallet');
      await seed('application', 'old-settings');
      await seed('wallet__enc_tmp', 'new-wallet', cipher: cipher);
      await seed('application__enc_tmp', 'new-settings', cipher: cipher);
      await marker('committed', ['wallet', 'application']);
      await file('wallet.hive').rename(file('wallet.hive.plain.bak').path);
      await file('wallet__enc_tmp.hive').rename(file('wallet.hive').path);
      await migrate(boxes: ['wallet', 'application']);
      expect(
        (await PrjHiveOpener.openBox<String>('wallet')).get('record'),
        'new-wallet',
      );
      expect(
        (await PrjHiveOpener.openBox<String>('application')).get('record'),
        'new-settings',
      );
      expect(file('wallet.hive.plain.bak').existsSync(), isFalse);
      expect(file('application.hive.plain.bak').existsSync(), isFalse);
    },
  );

  test('missing replacement after commit preserves every original', () async {
    final key = HiveKeyStore.generateKey();
    keys = InMemoryHiveKeyStore(key);
    await seed('wallet', 'wallet-original');
    await seed('application', 'settings-original');
    final original = await file('wallet.hive').readAsBytes();
    await seed('wallet__enc_tmp', 'wallet-new', cipher: HiveAesCipher(key));
    await marker('committed', ['wallet', 'application']);
    await expectLater(
      migrate(boxes: ['wallet', 'application']),
      throwsA(isA<HiveEncryptionRecoveryException>()),
    );
    expect(await file('wallet.hive').readAsBytes(), original);
    expect(file('wallet__enc_tmp.hive').existsSync(), isTrue);
  });

  for (final state in ['committed', 'done']) {
    test('missing key at $state fails closed without creating a box', () async {
      await marker(state, ['wallet']);
      await expectLater(
        migrate(),
        throwsA(isA<HiveEncryptionRecoveryException>()),
      );
      expect(file('wallet.hive').existsSync(), isFalse);
      await expectLater(
        PrjHiveOpener.openBox<String>('wallet'),
        throwsA(isA<HiveEncryptionRecoveryException>()),
      );
    });
  }

  test('wrong key does not truncate encrypted data', () async {
    await seed('wallet', 'original');
    await migrate();
    final original = await file('wallet.hive').readAsBytes();
    keys = InMemoryHiveKeyStore(HiveKeyStore.generateKey());
    await expectLater(
      migrate(),
      throwsA(isA<HiveEncryptionRecoveryException>()),
    );
    expect(await file('wallet.hive').readAsBytes(), original);
  });

  test(
    'malformed state preserves the source and blocks normal reads',
    () async {
      await seed('wallet', 'original');
      final original = await file('wallet.hive').readAsBytes();
      await file(HiveEncryptionMigration.stateFileName).writeAsString('{');
      await expectLater(
        migrate(),
        throwsA(isA<HiveEncryptionRecoveryException>()),
      );
      expect(await file('wallet.hive').readAsBytes(), original);
      await expectLater(
        PrjHiveOpener.openBox<String>('wallet'),
        throwsA(isA<HiveEncryptionRecoveryException>()),
      );
    },
  );

  test(
    'ambiguous backup without a marker retains temporary replacements',
    () async {
      await seed('wallet', 'original');
      await seed('wallet__enc_tmp', 'replacement');
      await file('wallet.hive').rename(file('wallet.hive.plain.bak').path);
      final replacement = await file('wallet__enc_tmp.hive').readAsBytes();
      await expectLater(
        migrate(),
        throwsA(isA<HiveEncryptionRecoveryException>()),
      );
      expect(await file('wallet__enc_tmp.hive').readAsBytes(), replacement);
      expect(file('wallet.hive.plain.bak').existsSync(), isTrue);
    },
  );

  test('failed guard cannot be bypassed by an already open box', () async {
    final box = await Hive.openBox<String>('wallet');
    await box.put('record', 'original');
    PrjHiveOpener.failClosed(HiveEncryptionRecoveryException('locked'));
    await expectLater(
      PrjHiveOpener.openBox<String>('wallet'),
      throwsA(isA<HiveEncryptionRecoveryException>()),
    );
    expect(box.get('record'), 'original');
  });

  test(
    'key-store failure preserves the original and leaves migration retryable',
    () async {
      await seed('wallet', 'original');
      final original = await file('wallet.hive').readAsBytes();
      await expectLater(
        HiveEncryptionMigration.ensureMigrated(
          directory: directory,
          keyStore: _UnavailableKeys(),
          boxNames: ['wallet'],
        ),
        throwsA(isA<HiveEncryptionRecoveryException>()),
      );
      expect(await file('wallet.hive').readAsBytes(), original);
      await migrate();
      expect(
        (await PrjHiveOpener.openBox<String>('wallet')).get('record'),
        'original',
      );
    },
  );
}

class _UnavailableKeys implements HiveKeyStore {
  @override
  Future<List<int>?> readKey() async =>
      throw const FileSystemException('locked');
  @override
  Future<void> writeKey(List<int> key) async =>
      throw const FileSystemException('locked');
}
