import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('installed Firebase Apple packages share one native SDK version', () {
    final config = File('.dart_tool/package_config.json').absolute;
    final packages = jsonDecode(config.readAsStringSync())['packages'] as List;
    final pins = <String, String>{};
    final minimums = <String, String>{};
    for (final package in packages) {
      final name = package['name'] as String;
      final root = config.uri.resolve('${package['rootUri']}/');
      final manifest = File.fromUri(root.resolve('ios/$name/Package.swift'));
      if (!manifest.existsSync()) continue;
      final source = manifest.readAsStringSync();
      if (!source.contains('https://github.com/firebase/firebase-ios-sdk')) {
        continue;
      }
      final exact = RegExp(
        r'let firebaseSdkVersion: Version = "([^"]+)"',
      ).firstMatch(source);
      final minimum = RegExp(
        r'firebase-ios-sdk",\s*from: "([^"]+)"',
      ).firstMatch(source);
      expect(exact != null || minimum != null, isTrue, reason: name);
      if (exact != null) pins[name] = exact.group(1)!;
      if (minimum != null) minimums[name] = minimum.group(1)!;
    }
    expect(
      {...pins, ...minimums}.keys,
      containsAll([
        'firebase_core',
        'cloud_functions',
        'firebase_remote_config',
      ]),
    );
    final version = pins['firebase_core']!;
    for (final pin in pins.entries) {
      expect(pin.value, version, reason: pin.key);
    }
    final resolved = _versionNumber(version);
    for (final minimum in minimums.entries) {
      final required = _versionNumber(minimum.value);
      expect(resolved ~/ 1000000, required ~/ 1000000, reason: minimum.key);
      expect(resolved >= required, isTrue, reason: minimum.key);
    }
  });
}

int _versionNumber(String version) => version
    .split('.')
    .map(int.parse)
    .fold(0, (value, part) => value * 1000 + part);
