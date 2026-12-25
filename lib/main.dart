import 'dart:async';
import 'dart:io';

import 'package:app_config/export_app_config.dart';
import 'package:bridge/export_bridge.dart';
import 'package:catcher_2/catcher_2.dart';
import 'package:cc_sdk/export_cc_sdk.dart' hide getIt;
import 'package:cc_sdk_catcher/export_cc_sdk_catcher.dart';
import 'package:cc_sdk_ui/export_cc_sdk_ui.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:hive_ce/hive_ce.dart';
import 'package:message/export_message.dart';
import 'package:path_provider/path_provider.dart';
import 'package:theme/export_theme.dart';

import 'core/di/di.dart' hide getIt;
import 'core/di/hive_registrar.dart';
import 'core/logging/init_logger.dart';
import 'core/runner/app_runner.dart';

/// Production entry point. Storage QA uses its own entry point under tool/.
void main() {
  Directory? directory;
  final storage = HiveStorageBootstrap(
    prepare: () async {
      directory = await getApplicationDocumentsDirectory();
      Hive.init(directory!.path);
      await HiveRegistrar.registerAll();
    },
    migrate: () => HiveEncryptionMigration.ensureMigrated(
      directory: directory!,
      keyStore: SecureHiveKeyStore(),
    ),
    open: registerHiveBoxes,
    close: Hive.close,
  );
  unawaited(
    runBootstrap(
      () => _initializeApplication(storage),
      _runApplication,
      retryStorage: storage.initialize,
    ),
  );
}

Future<void> _initializeApplication(HiveStorageBootstrap storage) async {
  WidgetsFlutterBinding.ensureInitialized();

  // 0. Edge-to-Edge and System UI Configuration
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.light,
      statusBarBrightness: Brightness.dark,
      systemNavigationBarColor: Colors.transparent,
      systemNavigationBarIconBrightness: Brightness.dark,
    ),
  );
  await SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);

  // Orientation: phones portrait-only, tablets/foldables free. Applied
  // before the first frame (fire-and-forget) so a phone held sideways never
  // flashes a landscape UI; CcOrientationPolicyScope keeps it current after.
  final view = WidgetsBinding.instance.platformDispatcher.implicitView;
  if (view != null) {
    unawaited(
      CcOrientationPolicy.apply(view.physicalSize / view.devicePixelRatio),
    );
  }

  // 1. Environment Loading (Critical & Blocking for DI)
  // We load this first because initializeDependencies() depends on env variables.
  // This is very fast (~50ms) and prevents race conditions in the parallel block.
  await initEnv();

  await storage.initializeAlongside([
    _bootFirebase(),
    _bootDI(),
    _bootLocalization(),
  ]);
}

/// Runs startup and launch under the same fallback boundary.
@visibleForTesting
Future<void> runBootstrap(
  Future<void> Function() initialize,
  Future<void> Function() launch, {
  Future<void> Function()? retryStorage,
}) async {
  var attempt = initialize;
  while (true) {
    try {
      await attempt();
      break;
    } catch (error) {
      final hasRetry =
          error is HiveEncryptionRecoveryException &&
          error.hasRetry &&
          retryStorage != null;
      if (!hasRetry) {
        _showBootstrapFailure(error);
        return;
      }
      final retry = Completer<void>();
      _showBootstrapFailure(
        error,
        onRetry: () {
          if (retry.isCompleted) return;
          _showBootstrapFailure(error, hasRetrying: true);
          retry.complete();
        },
      );
      await retry.future;
      attempt = retryStorage!;
    }
  }
  try {
    await launch();
  } catch (error) {
    _showBootstrapFailure(error);
  }
}

void _showBootstrapFailure(
  Object error, {
  VoidCallback? onRetry,
  bool hasRetrying = false,
}) {
  final kind = error is HiveEncryptionRecoveryException ? error.kind : null;
  'Bootstrap blocked: ${kind?.name ?? 'services'}'.Log('Main');
  final messageKey = switch (kind) {
    HiveStorageFailureKind.temporarilyUnavailable =>
      PrjLocaleKeys.storage_bootstrap_unavailable,
    HiveStorageFailureKind.noSpace => PrjLocaleKeys.storage_bootstrap_no_space,
    HiveStorageFailureKind.keyUnavailable ||
    HiveStorageFailureKind.inconsistentState ||
    HiveStorageFailureKind.unreadableData =>
      PrjLocaleKeys.storage_bootstrap_recovery,
    HiveStorageFailureKind.unknown => PrjLocaleKeys.storage_bootstrap_unknown,
    null => PrjLocaleKeys.storage_bootstrap_startup,
  };
  final titleKey = hasRetrying
      ? PrjLocaleKeys.storage_bootstrap_opening_title
      : kind == null
      ? PrjLocaleKeys.storage_bootstrap_startup_title
      : PrjLocaleKeys.storage_bootstrap_title;
  runApp(
    MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: createLightTheme(),
      home: CcErrorPage(
        title: PrjLocalization.bootstrapText(titleKey),
        message: PrjLocalization.bootstrapText(
          hasRetrying ? PrjLocaleKeys.storage_bootstrap_opening : messageKey,
        ),
        retryText: PrjLocalization.bootstrapText(
          PrjLocaleKeys.storage_bootstrap_retry,
        ),
        onRetry: onRetry,
      ),
    ),
  );
}

/// Configures and launches the application shell.
Future<void> _runApplication() async {
  unawaited(getIt<AppLifecycleProvider>().uploadPendingCrashLogs());
  unawaited(getIt<CcAppAttestation>().activate());
  final logFile = await CcCrashLogPaths.resolveLogFile();
  // DI is ready here (boot step 2), so uncaught errors also go to the
  // registered crash reporter: Crashlytics plus the #crash Slack channel, in
  // every build mode (see `Dependencies.provideCrashReporter`).
  final crashReporter = getIt<CcCrashReporter>();
  Catcher2(
    rootWidget: const AppRunner(),
    ensureInitialized: false,
    debugConfig: CcCatcherBootstrap.debugOptions(
      logFile,
      crashReporter: crashReporter,
    ),
    releaseConfig: CcCatcherBootstrap.releaseOptions(
      logFile,
      crashReporter: crashReporter,
    ),
    profileConfig: CcCatcherBootstrap.profileOptions(
      logFile,
      crashReporter: crashReporter,
    ),
  );
}

Future<void> _bootFirebase() async {
  await Firebase.initializeApp();
}

Future<void> _bootDI() async {
  await initializeDependencies();
}

Future<void> _bootLocalization() async {
  await PrjLocalization.initialize();
}
