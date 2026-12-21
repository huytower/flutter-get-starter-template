import 'package:app_config/core/enum/environment.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile_flutter_template/core/runner/environment_runner.dart';

void main() {
  test('rejects a request to disable certificate checks before launch', () {
    expect(
      () => EnvironmentRunner.run(Environment.PROD, disableSsl: true),
      throwsUnsupportedError,
    );
  });
}
