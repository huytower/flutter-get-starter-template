import 'package:cc_sdk/export_cc_sdk.dart';
import 'package:cc_sdk_firebase/export_cc_sdk_firebase.dart';
import 'package:injectable/injectable.dart';
import 'package:theme/export_theme.dart';

import '../../../data/reporting/relay_crash_reporter.dart';
import '../../../data/reporting/relay_feedback_reporter.dart';
import '../../../data/reporting/slack_relay.dart';

/// Provides app-level dependencies built from external packages.
@module
abstract class Dependencies {
  /// The one owner of the theme mode, shared by the routing strategies (which
  /// build `MaterialApp`) and the Profile screen (which changes it).
  @lazySingleton
  ThemeProvider provideThemeProvider(
    ThemeModeStore store,
    AppStyleStore styleStore,
  ) => ThemeProvider(store, styleStore);

  /// Reaches the team's Slack channels through a Cloud Function, so no webhook
  /// URL (a secret) ships inside the app.
  @lazySingleton
  SlackRelay provideSlackRelay() => SlackRelay();

  /// User feedback and ratings go to the team's Slack channel.
  @lazySingleton
  CcFeedbackReporter provideFeedbackReporter(SlackRelay relay) =>
      RelayFeedbackReporter(relay);

  /// Errors go to Crashlytics and to the team's #crash Slack channel, in every
  /// build mode: uncaught ones through Catcher2's `CcCrashReporterHandler`,
  /// caught ones through `recordError` (e.g. `PrjBaseRepository.safeRequest`).
  @lazySingleton
  CcCrashReporter provideCrashReporter(
    CcFirebaseCrashReporter crashlytics,
    CcDeviceInfoService deviceInfo,
    CcAppAttestation attestation,
    SlackRelay relay,
  ) => CcCompositeCrashReporter([
    crashlytics,
    RelayCrashReporter(
      relay,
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
