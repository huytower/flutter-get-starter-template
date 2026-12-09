import 'package:cc_micro_features/export_micro_features.dart'
    show AuthCancelledFailure, DeleteAccountConfirmSheet, authFailureMessage;
import 'package:cc_sdk_ui/export_cc_sdk_ui.dart';
import 'package:easy_localization/easy_localization.dart' as el;
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:message/export_message.dart';

import '../../../firestore/enum/logout_result.dart';
import '../get_x/profile_controller.dart';

/// Delete-account and log-out links, shown only while signed in.
class ProfileAccountActions extends StatelessWidget {
  const ProfileAccountActions({super.key, required this.controller});

  final ProfileController controller;

  @override
  Widget build(BuildContext context) {
    return Obx(
      () => controller.hasLoggedIn
          ? Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                _buildDeleteAccountText(context),
                const CcSpaceMD(),
                _buildLogoutButton(context),
                const CcSpaceMD(),
              ],
            )
          : const SizedBox.shrink(),
    );
  }

  Widget _buildLogoutButton(BuildContext context) {
    return Obx(() {
      final block = controller.logoutBlock;

      return Column(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          CcBouncing(
            onTap: block == null ? () => _handleLogout(context) : null,
            child: CcText(
              el.tr(PrjLocaleKeys.auth_logout),
              textStyle: context.ccTextTheme.bodySmall?.copyWith(
                color: block == null
                    ? context.ccColorScheme.onSurfaceVariant
                    : context.ccColorScheme.onSurfaceVariant.withOpacity(0.4),
                fontWeight: FontWeight.w500,
              ),
              align: Alignment.center,
              textAlign: TextAlign.center,
            ),
          ),
        ],
      );
    });
  }

  Future<void> _handleLogout(BuildContext context) async {
    final result = await controller.logout(context);
    if (result == null || !context.mounted) return;

    CcSnackBarHelper.showErrorSnackBar(
      context: context,
      message: switch (result) {
        LogoutResult.offline => el.tr(
          PrjLocaleKeys.sync_logout_blocked_offline,
        ),
        LogoutResult.pendingSync => el.tr(
          PrjLocaleKeys.sync_logout_blocked_pending,
        ),
        LogoutResult.success => '',
      },
    );
  }

  Widget _buildDeleteAccountText(BuildContext context) {
    return CcBouncing(
      onTap: () async {
        await DeleteAccountConfirmSheet.show(
          context,
          accountLabel: controller.accountLabel,
          onConfirm: () async {
            final result = await controller.deleteAccount();

            result.when(
              (success) {
                // We stay on this page: the Obx wrappers switch it to the
                // guest state because session.clearSession() was called. That
                // change alone is easy to miss, so confirm it explicitly.
                if (context.mounted) {
                  CcSnackBarHelper.showSuccessSnackBar(
                    context: context,
                    message: el.tr(PrjLocaleKeys.profile_delete_success),
                  );
                }
              },
              (failure) {
                // Dismissing the Apple/Google re-authentication sheet is not
                // an error.
                if (failure is AuthCancelledFailure) return;
                if (context.mounted) {
                  CcSnackBarHelper.showErrorSnackBar(
                    context: context,
                    message: authFailureMessage(failure),
                  );
                }
              },
            );
          },
        );
      },
      child: CcText(
        el.tr(PrjLocaleKeys.profile_delete_account),
        textStyle: context.ccTextTheme.bodySmall?.copyWith(
          color: context.ccColorScheme.onSurfaceVariant,
          fontWeight: FontWeight.w500,
        ),
        align: Alignment.center,
        textAlign: TextAlign.center,
      ),
    );
  }
}
