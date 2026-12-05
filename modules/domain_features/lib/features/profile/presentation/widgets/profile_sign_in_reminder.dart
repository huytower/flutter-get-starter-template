import 'package:cc_sdk_ui/export_cc_sdk_ui.dart';
import 'package:easy_localization/easy_localization.dart' as el;
import 'package:flutter/material.dart';
import 'package:message/export_message.dart';

/// Dismissible reminder explaining why the user should sign in: it keeps their
/// financial data safe. Tapping the card navigates to the login screen. Styled
/// like the profile card (primary gradient with on-primary text).
class ProfileSignInReminder extends StatelessWidget {
  const ProfileSignInReminder({
    super.key,
    required this.onDismiss,
    required this.onTap,
  });

  final VoidCallback onDismiss;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = context.ccColorScheme;

    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: double.infinity,
        padding: EdgeInsets.only(
          left: context.respPadding(CcPaddingParams.PAGE_SM),
          top: context.respPadding(CcPaddingParams.SPACE_SM),
          bottom: context.respPadding(CcPaddingParams.SPACE_SM),
          right: context.respPadding(CcPaddingParams.SPACE_XS),
        ),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [scheme.primary, scheme.primaryContainer],
          ),
          borderRadius: context.brLg,
          boxShadow: [
            BoxShadow(
              color: scheme.primary.withOpacity(0.2),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Padding(
                padding: EdgeInsets.symmetric(
                  vertical: context.respPadding(CcPaddingParams.SPACE_XS),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    CcText(
                      el.tr(PrjLocaleKeys.profile_sign_in_reminder_title),
                      maxLines: 2,
                      textStyle: context.ccTextTheme.titleSmall?.copyWith(
                        fontWeight: CcTypographyParams.bold,
                        color: scheme.onPrimary,
                      ),
                    ),
                    const CcSpaceXS(),
                    CcText(
                      el.tr(PrjLocaleKeys.profile_sign_in_reminder_body),
                      maxLines: 4,
                      textStyle: context.ccTextTheme.bodySmall?.copyWith(
                        color: scheme.onPrimary.withOpacity(0.85),
                      ),
                    ),
                    const CcSpaceXS(),
                    CcText(
                      el.tr(PrjLocaleKeys.profile_sign_in_reminder_commitment),
                      maxLines: 3,
                      textStyle: context.ccTextTheme.bodySmall?.copyWith(
                        color: scheme.onPrimary,
                        fontWeight: CcTypographyParams.bold,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            GestureDetector(
              onTap: onDismiss,
              child: IconButton(
                onPressed: null,
                icon: const Icon(Icons.close_rounded),
                iconSize: context.respIconSize(baseSize: 18),
                color: scheme.onPrimary.withOpacity(0.85),
                visualDensity: VisualDensity.compact,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
