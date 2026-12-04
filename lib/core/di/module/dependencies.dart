import 'package:app_config/core/config/app/prj_env.dart';
import 'package:app_config/data/datasources/local/box/app_storage/prj_app_storage.dart';
import 'package:cc_sdk/export_cc_sdk.dart';
import 'package:cc_sdk_firebase/export_cc_sdk_firebase.dart';
import 'package:cc_sdk_slack/export_cc_sdk_slack.dart';
import 'package:injectable/injectable.dart';
import 'package:theme/presentation/provider/theme_provider.dart';

/// Provides app-level dependencies built from external packages.
@module
abstract class Dependencies {
  /// Single [ThemeProvider] instance shared across all routing strategies.
  @lazySingleton
  ThemeProvider provideThemeProvider() =>
      ThemeProvider(initialDarkMode: PrjAppStorage.instance.hasDarkMode);

  /// User feedback goes to the team's Slack channel. To send it through a
  /// backend instead, return another [CcFeedbackReporter] here.
  @lazySingleton
  CcFeedbackReporter provideFeedbackReporter() =>
      CcSlackFeedbackReporter(webhookUrl: PrjEnv.slackFeedbackWebhookUrl);

  /// Errors go to Crashlytics and to the team's #crash Slack channel, in every
  /// build mode: uncaught ones through Catcher2's `CcCrashReporterHandler`,
  /// caught ones through `recordError` (e.g. `PrjBaseRepository.safeRequest`).
  @lazySingleton
  CcCrashReporter provideCrashReporter(
    CcFirebaseCrashReporter crashlytics,
    CcDeviceInfoService deviceInfo,
    CcAppAttestation attestation,
  ) => CcCompositeCrashReporter([
    crashlytics,
    CcSlackCrashReporter(
      webhookUrl: PrjEnv.slackCrashWebhookUrl,
      deviceInfo: deviceInfo,
      attestation: attestation,
      ignoredErrors: _slackIgnoredErrors,
    ),
  ]);
}

/// Errors that stay out of the #crash channel (Crashlytics still records
/// them). App Check answers "Too many attempts" or "App attestation failed" when a device
/// asks for tokens in debug/emulator mode, and Phone Auth session expiration/resend
/// are normal auth retry flows, so they are not bugs to chase.
final List<Pattern> _slackIgnoredErrors = [
  RegExp('firebase_app_check.*Too many attempts', caseSensitive: false),
  RegExp('App attestation failed', caseSensitive: false),
  RegExp('Failed to exchange debug token', caseSensitive: false),
  RegExp('Verification session expired or missing', caseSensitive: false),
  RegExp('No Recaptcha Enterprise siteKey configured', caseSensitive: false),
];
