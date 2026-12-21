import 'package:bridge/export_bridge.dart';
import 'package:cc_sdk/export_cc_sdk.dart' hide getIt;
import 'package:cc_sdk_ui/export_cc_sdk_ui.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:injectable/injectable.dart';
import 'package:message/export_message.dart';
import 'package:theme/export_theme.dart';

import 'config/auto_route/app_router.dart';
import 'routing_strategy.dart';

/// [RoutingStrategy] backed by the `auto_route` package.
@LazySingleton(as: RoutingStrategy)
class AutoRouteStrategy extends RoutingStrategy {
  final AppRouter _appRouter;
  final CcAnalytics _analytics;
  final AccountCleanupProvider _cleanup;

  AutoRouteStrategy(
    ThemeProvider themeProvider,
    this._appRouter,
    this._analytics,
    this._cleanup,
  ) : super(themeProvider);

  @override
  Widget buildApp() {
    final result = buildThemedApp((context, themeProvider) {
      return MaterialApp.router(
        debugShowCheckedModeBanner: false,
        theme: createLightTheme(themeProvider.style),
        darkTheme: createDarkTheme(themeProvider.style),
        themeMode: themeProvider.themeMode,
        routerConfig: _appRouter.config(
          navigatorObservers: () => [?_analytics.navigatorObserver],
        ),
        locale: PrjLocalization.getCurrentLocale(context),
        localizationsDelegates: context.localizationDelegates,
        supportedLocales: context.supportedLocales,
        builder: (context, child) {
          return CcOrientationPolicyScope(
            child: CcKeyboardHelper.dismissOnTap(
              child: PrjPageBackground(child: _cleanup.wrap(child ?? const SizedBox.shrink())),
              context: context,
            ),
          );
        },
      );
    });
    return result;
  }
}
