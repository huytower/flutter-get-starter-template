import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  final workflow = File(
    '.github/workflows/firebase-app-distribution.yml',
  ).readAsStringSync();
  final android = File('android/fastlane/Fastfile').readAsStringSync();
  final jobs = RegExp(
    r'^  ([a-z][a-z-]*):',
    multiLine: true,
  ).allMatches(workflow).toList();

  String job(String name) {
    final index = jobs.indexWhere((match) => match.group(1) == name);
    expect(index, greaterThanOrEqualTo(0));
    return workflow.substring(
      jobs[index].start,
      index + 1 < jobs.length ? jobs[index + 1].start : workflow.length,
    );
  }

  test('quality and unsigned PR builds use only public app configuration', () {
    for (final name in ['quality-check', 'pr-build-test']) {
      final configuration = job(name);
      expect(
        configuration,
        contains(r"environment: ${{ format('{0}-ci', inputs.app || 'qltc') }}"),
      );
      expect(configuration, isNot(contains('secrets.')));
      expect(configuration, contains('vars.FIREBASE_ANDROID_API_KEY'));
      expect(configuration, contains('vars.FIREBASE_IOS_API_KEY'));
    }
    expect(job('backend-check'), isNot(contains('environment:')));
    expect(job('backend-check'), isNot(contains('secrets.')));
  });

  test('store jobs select the app environment and classify credentials', () {
    for (final name in ['android-distribute', 'ios-distribute']) {
      expect(job(name), contains(r"environment: ${{ inputs.app || 'qltc' }}"));
    }
    final secrets = RegExp(
      r'\$\{\{ secrets\.([A-Z0-9_]+) \}\}',
    ).allMatches(workflow).map((match) => match.group(1)).toSet();
    expect(secrets, {
      'KEYSTORE_BASE64',
      'KEYSTORE_PASSWORD',
      'KEY_PASSWORD',
      'APPLE_CERTIFICATE_BASE64',
      'APPLE_CERTIFICATE_PASSWORD',
      'APP_STORE_CONNECT_KEY_CONTENT',
      'GOOGLE_PLAY_SERVICE_ACCOUNT_JSON',
      'SYMBOLS_ARCHIVE_PASSWORD',
    });
    expect(job('android-distribute'), contains('vars.KEY_ALIAS'));
    expect(job('ios-distribute'), contains('vars.APP_STORE_CONNECT_KEY_ID'));
    expect(job('ios-distribute'), contains('vars.APP_STORE_CONNECT_ISSUER_ID'));
    expect(workflow, isNot(contains('FIREBASE_SERVICE_CREDENTIALS')));
    expect(android, contains('ENV["GOOGLE_PLAY_SERVICE_ACCOUNT_JSON"]'));
    expect(android, isNot(contains('FIREBASE_SERVICE_CREDENTIALS')));
  });
}
