import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('iOS release compiles foreground location authorization only', () {
    final lane = File('ios/fastlane/Fastfile').readAsStringSync();
    final flag = lane.indexOf('ENV["BYPASS_PERMISSION_LOCATION_ALWAYS"] = "1"');
    expect(flag, greaterThanOrEqualTo(0));
    expect(flag, lessThan(lane.indexOf('flutter build ios')));
    expect(flag, lessThan(lane.indexOf('build_app(')));

    final pods = File('ios/Podfile').readAsStringSync();
    expect(pods, contains("'BYPASS_PERMISSION_LOCATION_ALWAYS=1'"));
    expect(pods, contains("'PERMISSION_LOCATION=0'"));
    expect(pods, contains("'PERMISSION_LOCATION_WHENINUSE=1'"));
    expect(pods, isNot(contains("'PERMISSION_LOCATION=1'")));

    final plist = File('ios/Runner/Info.plist').readAsStringSync();
    expect(plist, contains('<key>NSLocationWhenInUseUsageDescription</key>'));
    expect(
      plist,
      isNot(
        contains('<key>NSLocationAlwaysAndWhenInUseUsageDescription</key>'),
      ),
    );
    expect(plist, isNot(contains('<string>location</string>')));
  });

  test(
    'installed geolocator Swift package supports the release bypass flag',
    () {
      final config = File('.dart_tool/package_config.json').absolute;
      final packages =
          jsonDecode(config.readAsStringSync())['packages'] as List;
      final plugin = packages.singleWhere(
        (entry) => entry['name'] == 'geolocator_apple',
      );
      final root = config.uri.resolve('${plugin['rootUri']}/');
      final manifest = File.fromUri(
        root.resolve('darwin/geolocator_apple/Package.swift'),
      ).readAsStringSync();
      expect(
        manifest,
        contains('environment["BYPASS_PERMISSION_LOCATION_ALWAYS"]'),
      );
      expect(manifest, contains('.define("BYPASS_PERMISSION_LOCATION_ALWAYS"'));
    },
  );
}
