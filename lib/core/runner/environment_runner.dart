import 'package:app_config/core/config/http/http_client/http_client_config.dart';
import 'package:app_config/core/enum/environment.dart';

import '../../main.dart' as runner;

/// Environment-specific application runner.
/// Handles environment setup and HTTP configuration.
class EnvironmentRunner {
  /// Runs the application with the specified environment configuration.
  static void run(Environment environment, {bool disableSsl = false}) {
    if (disableSsl) {
      throw UnsupportedError('Certificate validation is required.');
    }
    HttpClientConfig.environment = environment;
    runner.main();
  }
}
