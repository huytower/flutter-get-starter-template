import 'dart:convert';
import 'dart:io';

/// One release identity for Android and iOS, including local and CI builds.
class ReleaseVersion {
  const ReleaseVersion(this.name, this.buildNumber);

  final String name;
  final int buildNumber;

  factory ReleaseVersion.fromPubspec(String source) {
    final versions = const LineSplitter()
        .convert(source)
        .where((line) => line.startsWith('version:'))
        .toList();
    if (versions.length != 1) {
      throw const FormatException('pubspec.yaml needs exactly one version');
    }
    var value = versions.single
        .substring('version:'.length)
        .split('#')
        .first
        .trim();
    if (value.length >= 2 &&
        ((value.startsWith('"') && value.endsWith('"')) ||
            (value.startsWith("'") && value.endsWith("'")))) {
      value = value.substring(1, value.length - 1);
    }
    final match = RegExp(
      r'^(0|[1-9]\d*)\.(0|[1-9]\d*)\.(0|[1-9]\d*)\+([1-9]\d*)$',
    ).firstMatch(value);
    final number = match == null ? null : int.tryParse(match.group(4)!);
    if (match == null || number == null || number > 2100000000) {
      throw const FormatException(
        'Use version: x.y.z+N with a shared build number from 1 to 2100000000',
      );
    }
    return ReleaseVersion(value.split('+').first, number);
  }
}

void main() {
  try {
    final manifest = File.fromUri(Platform.script.resolve('../pubspec.yaml'));
    final version = ReleaseVersion.fromPubspec(manifest.readAsStringSync());
    stdout.writeln(
      jsonEncode({'name': version.name, 'buildNumber': version.buildNumber}),
    );
  } on FormatException catch (error) {
    stderr.writeln(error.message);
    exitCode = 1;
  }
}
