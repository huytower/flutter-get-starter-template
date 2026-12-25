/// Guards against accidentally shipping the synthetic storage QA harness.
abstract final class ReleaseEntrypointPolicy {
  static void verifyTarget(String? target) {
    if (target != null &&
        target.isNotEmpty &&
        target != 'lib/main.dart' &&
        target != 'lib/main_prod.dart') {
      throw StateError('Release target must be a production entry point');
    }
  }

  static void verifySource(String path, String source) {
    final directives = RegExp(r"""(?:import|export|part)\s+['"]([^'"]+)['"]""");
    for (final match in directives.allMatches(source)) {
      final uri = match.group(1)!;
      if (uri.contains('storage_qa') || uri.contains('/tool/')) {
        throw StateError('QA/tool dependency in production source: $path');
      }
    }
  }

  static void verifyLane(String source) {
    for (final line in source.split('\n')) {
      if (line.contains('sh(') &&
          line.contains('flutter build ') &&
          !line.contains('--target lib/main.dart')) {
        throw StateError('Release lane must pin --target lib/main.dart');
      }
    }
  }
}
