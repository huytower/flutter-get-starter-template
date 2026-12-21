part of 'profile_page.dart';

extension _ProfilePageDetails on ProfilePage {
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
        LogoutResult.cleanupFailed => el.tr(PrjLocaleKeys.app_error_retry),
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

  Widget _buildFooter(BuildContext context) {
    final scheme = context.ccColorScheme;
    final textTheme = context.ccTextTheme;

    return Column(
      children: [
        const CcSpaceSM(),
        CcText(
          el.tr(PrjLocaleKeys.app_slogan),
          maxLines: 2,
          textStyle: textTheme.bodySmall?.copyWith(
            color: scheme.onSurfaceVariant.withOpacity(0.8),
          ),
          textAlign: TextAlign.center,
          align: Alignment.center,
        ),
        const CcSpaceXS(),
        _buildContactBox(
          context,
          role: el.tr(PrjLocaleKeys.app_role_hr),
          name: el.tr(PrjLocaleKeys.app_author_hr_name),
          email: el.tr(PrjLocaleKeys.app_author_hr_email),
        ),
        _buildContactBox(
          context,
          role: el.tr(PrjLocaleKeys.app_role_tech),
          name: el.tr(PrjLocaleKeys.app_author_tech_name),
          email: el.tr(PrjLocaleKeys.app_author_tech_email),
        ),
        GestureDetector(
          onLongPress: () => controller.openCrashLogViewer(context),
          child: CcText(
            el.tr(PrjLocaleKeys.app_address),
            textStyle: textTheme.labelSmall?.copyWith(
              color: scheme.onSurfaceVariant.withOpacity(0.5),
            ),
            textAlign: TextAlign.center,
            align: Alignment.center,
          ),
        ),
      ],
    );
  }

  Widget _buildContactBox(
    BuildContext context, {
    required String role,
    required String name,
    required String email,
  }) {
    final scheme = context.ccColorScheme;
    final textTheme = context.ccTextTheme;
    final baseStyle = textTheme.labelSmall ?? const TextStyle();

    return InkWell(
      onTap: () {
        Clipboard.setData(ClipboardData(text: email));
        CcSnackBarHelper.showSuccessSnackBar(
          context: context,
          message: el.tr(
            PrjLocaleKeys.app_copied_email,
            namedArgs: {'email': email},
          ),
        );
      },
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Flexible(
            child: Text.rich(
              TextSpan(
                text: '$role · ',
                style: baseStyle.copyWith(color: scheme.onSurface),
                children: [
                  TextSpan(
                    text: email,
                    style: baseStyle.copyWith(
                      color: scheme.primary,
                      fontWeight: FontWeight.w400,
                    ),
                  ),
                ],
              ),
              textAlign: TextAlign.center,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          const CcSpaceSM(),
          CcPackIcon(
            Icons.copy_rounded,
            size: 16,
            color: scheme.onSurfaceVariant.withOpacity(0.6),
          ),
        ],
      ),
    );
  }
}
