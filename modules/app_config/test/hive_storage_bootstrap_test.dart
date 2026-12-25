import 'dart:async';
import 'dart:io';

import 'package:app_config/export_app_config.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test(
    'storage retry does not repeat preparation or reopen after success',
    () async {
      var prepares = 0;
      var migrations = 0;
      var opens = 0;
      var closes = 0;
      final storage = HiveStorageBootstrap(
        prepare: () async {
          prepares++;
        },
        migrate: () async {
          if (++migrations == 1) {
            throw const FileSystemException('full', '', OSError('full', 28));
          }
        },
        open: () async {
          opens++;
        },
        close: () async {
          closes++;
        },
      );
      await expectLater(
        storage.initialize(),
        throwsA(
          isA<HiveEncryptionRecoveryException>().having(
            (e) => e.kind,
            'kind',
            HiveStorageFailureKind.noSpace,
          ),
        ),
      );
      await storage.initialize();
      await storage.initialize();
      expect(prepares, 1);
      expect(migrations, 2);
      expect(opens, 1);
      expect(closes, 2);
    },
  );

  test('concurrent callers share one attempt', () async {
    final release = Completer<void>();
    var migrations = 0;
    final storage = HiveStorageBootstrap(
      prepare: () async {},
      migrate: () async {
        migrations++;
        await release.future;
      },
      open: () async {},
      close: () async {},
    );
    final first = storage.initialize();
    final second = storage.initialize();
    expect(identical(first, second), isTrue);
    release.complete();
    await Future.wait([first, second]);
    expect(migrations, 1);
  });

  test(
    'an infrastructure failure outranks a retryable storage failure',
    () async {
      final release = Completer<void>();
      final storage = HiveStorageBootstrap(
        prepare: () async {},
        migrate: () async {
          await release.future;
          throw HiveEncryptionRecoveryException(
            'locked',
            kind: HiveStorageFailureKind.temporarilyUnavailable,
          );
        },
        open: () async {},
        close: () async {},
      );
      var hasFinished = false;
      final operation = storage.initializeAlongside([
        Future<void>.error(StateError('Firebase failed')),
      ]);
      final expected = expectLater(
        operation,
        throwsStateError,
      ).then((_) => hasFinished = true);
      await Future<void>.delayed(Duration.zero);
      expect(hasFinished, isFalse);
      release.complete();
      await expected;
    },
  );

  test('a failed box opening is closed before migration is retried', () async {
    final calls = <String>[];
    var opens = 0;
    final storage = HiveStorageBootstrap(
      prepare: () async {
        calls.add('prepare');
      },
      migrate: () async {
        calls.add('migrate');
      },
      open: () async {
        calls.add('open');
        if (++opens == 1)
          throw const FileSystemException('access', '', OSError('access', 13));
      },
      close: () async {
        calls.add('close');
      },
    );
    await expectLater(
      storage.initialize(),
      throwsA(isA<HiveEncryptionRecoveryException>()),
    );
    await storage.initialize();
    expect(calls, [
      'prepare',
      'migrate',
      'open',
      'close',
      'close',
      'migrate',
      'open',
    ]);
  });
}
