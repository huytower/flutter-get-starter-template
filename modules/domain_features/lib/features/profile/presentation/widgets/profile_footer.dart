import 'package:cc_sdk_ui/export_cc_sdk_ui.dart';
import 'package:easy_localization/easy_localization.dart' as el;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:message/export_message.dart';

import '../get_x/profile_controller.dart';

/// Slogan, contact addresses (tap to copy) and the hidden crash-log entry.
class ProfileFooter extends StatelessWidget {
  const ProfileFooter({super.key, required this.controller});

  final ProfileController controller;

  @override
  Widget build(BuildContext context) {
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
