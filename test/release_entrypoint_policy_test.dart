import 'package:flutter_test/flutter_test.dart';

import '../tool/release_entrypoint_policy.dart';

void main() {
  test('release targets allow production and reject QA', () {
    for (final target in [null, '', 'lib/main.dart', 'lib/main_prod.dart']) {
      expect(
        () => ReleaseEntrypointPolicy.verifyTarget(target),
        returnsNormally,
      );
    }
    expect(
      () => ReleaseEntrypointPolicy.verifyTarget(
        'tool/storage_qa/main_storage_qa.dart',
      ),
      throwsStateError,
    );
  });
  test('release sources reject QA import and export paths', () {
    for (final directive in ['import', 'export', 'part']) {
      expect(
        () => ReleaseEntrypointPolicy.verifySource(
          'lib/main.dart',
          "$directive '../tool/storage_qa/main_storage_qa.dart';",
        ),
        throwsStateError,
      );
    }
    expect(
      () => ReleaseEntrypointPolicy.verifySource(
        'lib/main.dart',
        "import 'package:app_config/export_app_config.dart';",
      ),
      returnsNormally,
    );
  });
  test('release lanes require a pinned production target', () {
    expect(
      () => ReleaseEntrypointPolicy.verifyLane(
        'UI.important("flutter build ios --config-only failed")',
      ),
      returnsNormally,
    );
    expect(
      () => ReleaseEntrypointPolicy.verifyLane(
        'sh("flutter build appbundle --release")',
      ),
      throwsStateError,
    );
    expect(
      () => ReleaseEntrypointPolicy.verifyLane(
        'sh("flutter build ios --target lib/main.dart --config-only --release")',
      ),
      returnsNormally,
    );
  });
}
