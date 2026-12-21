import 'package:auto_route/auto_route.dart';
import 'package:cc_bridge/export_cc_bridge.dart';
import 'package:cc_micro_features/export_micro_features.dart';
import 'package:domain_features/core/navigation/domain_router.gr.dart';
import 'package:domain_features/features/firestore/financial_data_sync_service.dart';
import 'package:easy_localization/easy_localization.dart' as el;
import 'package:flutter/material.dart';
import 'package:injectable/injectable.dart';
import 'package:message/export_message.dart';

import '../contracts/shell_route_paths.dart';

@LazySingleton(as: AuthCoordinator)
class AuthCoordinatorImpl implements AuthCoordinator {
  AuthCoordinatorImpl(this._sync);
  final FinancialDataSyncService _sync;
  bool _hasPreparing = false;
  @override
  void navigateToLogin(BuildContext context) async {
    if (_hasPreparing) return;
    _hasPreparing = true;
    try {
      await _sync.prepareForLogin();
      if (context.mounted) context.router.push(LoginRoute());
    } catch (_) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(el.tr(PrjLocaleKeys.app_error_general))),
        );
      }
    } finally {
      _hasPreparing = false;
    }
  }

  @override
  void navigateToPhoneAuth(BuildContext context) {
    context.router.push(const PhoneAuthRoute());
  }

  @override
  void navigateToDashboard(BuildContext context) {
    context.router.replacePath(ShellRoutePaths.mainNavigation);
  }

  @override
  void navigateToTerms(BuildContext context) {
    context.router.push(const TermsOfServiceRoute());
  }

  @override
  void navigateToPrivacyPolicy(BuildContext context) {
    context.router.push(const PrivacyPolicyRoute());
  }
}
