import 'package:cc_bridge/export_cc_bridge.dart' hide getIt;
import 'package:cc_micro_features/export_micro_features.dart'
    show AuthCancelledFailure, DeleteAccountConfirmSheet, authFailureMessage;
import 'package:cc_sdk_ui/export_cc_sdk_ui.dart';
import 'package:domain_features/core/di/di.dart';
import 'package:domain_features/core/get_x/prj_get_view.dart';
import 'package:easy_localization/easy_localization.dart' as el;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:message/export_message.dart';

import '../../../firestore/financial_data_sync_service.dart';
import '../get_x/profile_controller.dart';
import '../get_x/profile_groups_controller.dart';
import '../widgets/profile_page_header.dart';
import '../widgets/profile_settings_sections.dart';
import '../widgets/profile_sign_in_reminder.dart';
import '../widgets/profile_task_card.dart';

class ProfilePage extends PrjGetView<ProfileController> {
  const ProfilePage({super.key});

  @override
  bool get enableAppBar => false;

  @override
  bool get useSafeArea => false;

  @override
  Widget buildContent(BuildContext context) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (controller.openBirthYearPicker.value) {
        controller.pickBirthYear(context);
        controller.openBirthYearPicker.value = false;
      }
    });

    final hasDark = Theme.of(context).brightness == Brightness.dark;
    final scheme = context.ccColorScheme;
    final topPadding = MediaQuery.of(context).padding.top;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: (hasDark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark)
          .copyWith(
            statusBarColor: Colors.transparent,
            systemNavigationBarColor: scheme.background,
            systemNavigationBarIconBrightness: hasDark
                ? Brightness.light
                : Brightness.dark,
          ),
      child: CcSideSafeArea(
        bleedCoverEnd: true,
        child: LayoutBuilder(
          builder: (context, constraints) => SingleChildScrollView(
            padding: EdgeInsets.only(
              // Two-column mode centres and caps itself (CcTwoColumn).
              left: CcTwoColumn.shouldUse(context)
                  ? 0
                  : CcMaxWidth.insetFor(constraints.maxWidth),
              right: CcTwoColumn.shouldUse(context)
                  ? 0
                  : CcMaxWidth.insetFor(constraints.maxWidth),
              // The floating navigation bar hovers over the page
              // (Scaffold.extendBody), so its height arrives as the bottom
              // inset: leave that much room under the last card.
              bottom: MediaQuery.paddingOf(context).bottom,
            ),
            child: CcTwoColumn.shouldUse(context)
                ? _buildTwoColumnContent(context, topPadding)
                : _buildScrollContent(context, topPadding),
          ),
        ),
      ),
    );
  }

  /// Kept, like the page's own controller, across tab switches.
  ProfileGroupsController get _groups =>
      Get.isRegistered<ProfileGroupsController>()
      ? Get.find<ProfileGroupsController>()
      : Get.put<ProfileGroupsController>(
          getIt<ProfileGroupsController>(),
          permanent: true,
        );

  Widget _buildProfileHeader(BuildContext context) {
    return Obx(() {
      return Hero(
        tag: 'profile_hero_banner',
        child: ProfilePageHeader(
          user: controller.user.value,
          displayName: controller.displayName,
          level: controller.userLevel.status.value.level,
          daysToNextAudit: controller.daysToNextAudit,
          levelStatus: controller.userLevel.status.value,
          syncService: controller.syncService,
          initialFlipped: controller.settings.value.hasHeaderFlipped,
          onFlip: controller.setHeaderFlipped,
          onEditName: () => controller.pickDisplayName(context),
          onLinkAccount: () => controller.handleLinkAccountTap(context),
          onAvatarTap: controller.hasLoggedIn
              ? null
              : () => controller.handleAvatarTap(context),
          onLinkPhone: () => controller.handlePhoneLinkTap(context),
        ),
      );
    });
  }

  Widget _buildSignInReminder(BuildContext context) {
    return Obx(
      () => controller.showSignInReminder
          ? Padding(
              padding: EdgeInsets.only(
                bottom: context.respDim(CcPaddingParams.SPACE_MD),
              ),
              child: ProfileSignInReminder(
                onDismiss: controller.dismissSignInReminder,
                onTap: () => controller.handleLinkAccountTap(context),
              ),
            )
          : const SizedBox.shrink(),
    );
  }

  Widget _buildTaskCard(BuildContext context) {
    return ProfileTaskCard(
      guideline: controller.guideline,
      onOpen: (taskId) => controller.openGuidelineTask(context, taskId),
    );
  }

  Widget _buildAccountActions(BuildContext context) {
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

  Widget _buildScrollContent(BuildContext context, double topPadding) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SizedBox(height: topPadding + context.respDim(12)),
        CcContentPadding(child: _buildProfileHeader(context)),
        CcSymmetricPadding(
          horizontal: CcPaddingParams.PAGE_SM,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const CcSpaceMD(),
              CcContentPadding(child: _buildSignInReminder(context)),
              CcContentPadding(child: _buildTaskCard(context)),
              ProfileSettingsSections(controller: controller, groups: _groups),
              const CcSpaceXL(),
              _buildAccountActions(context),
              const CcSpaceSM(),
              _buildFooter(context),
              const CcSpaceSM(),
            ],
          ),
        ),
      ],
    );
  }

  /// Landscape tablet, three columns: the profile card, reminder, account
  /// actions and footer on the left; the settings groups across the other two.
  Widget _buildTwoColumnContent(BuildContext context, double topPadding) {
    // Small (~7") tablet: two even columns, the groups stay in one. Larger
    // tablets flow them over two, for three columns.
    final small = CcTwoColumn.hasSmallTablet(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SizedBox(height: topPadding + context.respDim(12)),
        CcTwoColumn(
          gap: 0,
          leftFlex: 1,
          rightFlex: 2,
          left: [
            _buildProfileHeader(context),
            CcSymmetricPadding(
              horizontal: CcPaddingParams.PAGE_SM,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const CcSpaceMD(),
                  _buildSignInReminder(context),
                  _buildTaskCard(context),
                  _buildAccountActions(context),
                  const CcSpaceSM(),
                  _buildFooter(context),
                  const CcSpaceSM(),
                ],
              ),
            ),
          ],
          right: [
            CcSymmetricPadding(
              horizontal: CcPaddingParams.PAGE_SM,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  ProfileSettingsSections(
                    controller: controller,
                    groups: _groups,
                    columns: small ? 1 : 2,
                  ),
                  const CcSpaceXL(),
                ],
              ),
            ),
          ],
        ),
      ],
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
          const CcSpaceXS(),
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
