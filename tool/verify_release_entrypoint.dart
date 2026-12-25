import 'dart:io';

import 'release_entrypoint_policy.dart';

Iterable<File> _sources(Directory directory) sync* {
  const excluded = {
    '.git',
    '.dart_tool',
    'build',
    'test',
    'tool',
    'example',
    'integration_test',
  };
  for (final entity in directory.listSync(followLinks: false)) {
    if (entity is Directory) {
      if (!excluded.contains(
        entity.uri.pathSegments.where((part) => part.isNotEmpty).last,
      )) {
        yield* _sources(entity);
      }
    } else if (entity is File &&
        entity.path.endsWith('.dart') &&
        entity.path.replaceAll('\\', '/').contains('/lib/')) {
      yield entity;
    }
  }
}

void main(List<String> arguments) {
  ReleaseEntrypointPolicy.verifyTarget(Platform.environment['FLUTTER_TARGET']);
  for (final target in arguments) {
    ReleaseEntrypointPolicy.verifyTarget(target);
  }
  for (final root in ['lib', 'modules', 'shared', 'cc_bridge']) {
    for (final source in _sources(Directory(root))) {
      ReleaseEntrypointPolicy.verifySource(
        source.path,
        source.readAsStringSync(),
      );
    }
  }
  for (final lane in ['android/fastlane/Fastfile', 'ios/fastlane/Fastfile']) {
    ReleaseEntrypointPolicy.verifyLane(File(lane).readAsStringSync());
  }
  stdout.writeln('Production entrypoint policy passed.');
}
