import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  final android = File(
    'android/fastlane/Fastfile',
  ).readAsStringSync().replaceAll('\r\n', '\n');
  final ios = File('ios/fastlane/Fastfile').readAsStringSync();
  final workflow = File(
    '.github/workflows/firebase-app-distribution.yml',
  ).readAsStringSync().replaceAll('\r\n', '\n');
  final gradle = File('android/app/build.gradle.kts').readAsStringSync();

  for (final lane in {'android': android, 'ios': ios}.entries) {
    test('${lane.key} distribution pins protected release build settings', () {
      final commands = lane.value
          .split('\n')
          .where(
            (line) => line.contains('sh(') && line.contains('flutter build '),
          );
      expect(commands, hasLength(1));
      for (final command in commands) {
        expect(command, contains('--target lib/main.dart'));
        expect(command, contains('--release'));
        expect(command, contains('--obfuscate'));
        expect(
          command,
          contains('--split-debug-info=build/symbols/${lane.key}'),
        );
      }
      final archive = lane.value.indexOf(
        'bash scripts/archive_release_symbols.sh ${lane.key} ',
      );
      final upload = lane.value.indexOf(
        lane.key == 'android'
            ? '    upload_to_play_store('
            : '    upload_to_testflight(',
      );
      expect(archive, greaterThan(0));
      expect(upload, greaterThan(archive));
      expect(
        lane.value.indexOf('archive_release_symbols.sh --check'),
        lessThan(archive),
      );
      expect(lane.value, contains('SYMBOLS_ARCHIVE_PASSWORD'));
    });
  }

  test('CI preserves encrypted archives and supplies the archive secret', () {
    final distribution = workflow.substring(
      workflow.indexOf('  android-distribute:'),
    );
    expect(
      RegExp(
        'uses: actions/upload-artifact@ea165f8d65b6e75b540449e92b4886f43607fa02',
      ).allMatches(distribution),
      hasLength(3),
    );
    expect(
      RegExp(r'path: build/symbol-archives/\*\.gpg').allMatches(distribution),
      hasLength(2),
    );
    expect(RegExp('retention-days: 90').allMatches(distribution), hasLength(2));
    expect(
      RegExp(
        r'SYMBOLS_ARCHIVE_PASSWORD: \$\{\{ secrets.SYMBOLS_ARCHIVE_PASSWORD \}\}',
      ).allMatches(distribution),
      hasLength(4),
    );
    expect(distribution, isNot(contains('path: build/symbols/')));
  });

  test(
    'backend gate uses Node 22 demo emulators and manual checks do not publish',
    () {
      final backend = workflow.substring(
        workflow.indexOf('  backend-check:'),
        workflow.indexOf('  # 2. PR Smoke Test:'),
      );
      expect(backend, contains("node-version: '22.24.0'"));
      expect(backend, contains('--project demo-mobile-ownership'));
      expect(backend, contains('--only auth,firestore,functions'));
      expect(backend, isNot(contains('secrets.')));
      expect(backend, isNot(contains('firebase deploy')));
      expect(
        backend,
        contains('node review_migration.mjs fixtures/empty_ledger.json'),
      );
      expect(workflow, contains('default: false\n        type: boolean'));
      expect(
        RegExp(
          'needs: \\[quality-check, backend-check\\]',
        ).allMatches(workflow),
        hasLength(3),
      );
      expect(
        RegExp('inputs.release == true').allMatches(workflow),
        hasLength(2),
      );
    },
  );

  test('only PR compilation opts out of Android signing', () {
    final prStart = workflow.indexOf('  pr-build-test:');
    final distributionStart = workflow.indexOf('  android-distribute:');
    final pr = workflow.substring(prStart, distributionStart);
    expect(pr, contains("ANDROID_COMPILE_ONLY: 'true'"));
    expect(pr, contains('--target lib/main.dart'));
    expect(pr, isNot(contains('KEYSTORE_BASE64')));
    expect(
      workflow.substring(distributionStart),
      isNot(contains("ANDROID_COMPILE_ONLY: 'true'")),
    );
    expect(android, contains('Distribution cannot use ANDROID_COMPILE_ONLY'));
    expect(gradle, contains('System.getenv("ANDROID_COMPILE_ONLY") == "true"'));
    expect(gradle, contains('signingConfig = if (hasCompileOnly) null'));
    expect(gradle, isNot(contains('signingConfigs.getByName("debug")')));
    expect(
      gradle,
      contains('"storeFile", "storePassword", "keyAlias", "keyPassword"'),
    );
    expect(gradle, contains('storeFile!!.isFile'));
  });

  test(
    'Android uploads binaries only and preserves the AAB after store failure',
    () {
      for (final option in [
        'metadata',
        'changelogs',
        'images',
        'screenshots',
      ]) {
        expect(android, contains('skip_upload_$option: true'));
      }
      final androidJob = workflow.substring(
        workflow.indexOf('  android-distribute:'),
        workflow.indexOf('  ios-distribute:'),
      );
      expect(androidJob, contains('name: Preserve Android App Bundle'));
      expect(
        androidJob,
        contains(
          "always() && !cancelled() && hashFiles('build/app/outputs/bundle/*Release/*.aab') != ''",
        ),
      );
      expect(
        androidJob,
        contains('path: build/app/outputs/bundle/*Release/*.aab'),
      );
      expect(android, contains('languages are not supported for translation'));
      expect(
        android,
        contains('This setting is separate from Fastlane metadata uploads.'),
      );
      expect(android, contains('    raise\n'));
    },
  );
}
