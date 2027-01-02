import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import '../tool/release_version.dart';

void main() {
  test('release identity comes from the reusable project manifest', () {
    for (final value in ['2.1.1+250', '"2.1.1+250"', "'2.1.1+250' # release"]) {
      final version = ReleaseVersion.fromPubspec(
        'name: another_app\nversion: $value\n',
      );
      expect(version.name, '2.1.1');
      expect(version.buildNumber, 250);
    }
    final version = ReleaseVersion.fromPubspec('version: 1.0.0+1\r\n');
    expect(version.name, '1.0.0');
    expect(version.buildNumber, 1);
  });

  test(
    'invalid or ambiguous store versions fail instead of guessing a build',
    () {
      for (final source in [
        'name: example',
        'version: 1.0.0+1\nversion: 1.0.0+2',
        'version: 1.0.0',
        'version: "',
        "version: '",
        'version: 1.0.0+0',
        'version: 1.0.0+-1',
        'version: 1.0.0+01',
        'version: 1.0.0+2100000001',
        'version: 1.0.0+999999999999999999999999999',
        'version: 1.0.0+ci-number',
        'version: 1.0.0-beta+1',
        'version: 01.0.0+1',
      ]) {
        expect(
          () => ReleaseVersion.fromPubspec(source),
          throwsFormatException,
          reason: source,
        );
      }
    },
  );

  test('both lanes pass the same manifest identity to Flutter and symbols', () {
    for (final platform in ['android', 'ios']) {
      final lane = File('$platform/fastlane/Fastfile').readAsStringSync();
      expect(lane, contains('dart run tool/release_version.dart'));
      expect(
        lane,
        contains('--build-name=#{version_name} --build-number=#{build_number}'),
      );
      expect(
        lane,
        contains('archive_release_symbols.sh $platform #{build_number}'),
      );
      expect(lane, isNot(contains('ENV["BUILD_NUMBER"]')));
      expect(lane, isNot(contains('latest_testflight_build_number')));
    }
    final workflow = File(
      '.github/workflows/firebase-app-distribution.yml',
    ).readAsStringSync();
    expect(workflow, isNot(contains('BUILD_NUMBER:')));
    final gradle = File('android/app/build.gradle.kts').readAsStringSync();
    expect(gradle, isNot(contains('System.getenv("BUILD_NUMBER")')));
  });
}
