import 'package:cc_sdk_ui/export_cc_sdk_ui.dart';
import 'package:easy_localization/easy_localization.dart' as el;
import 'package:flutter/material.dart';
import 'package:message/export_message.dart';

/// Dismissible reminder explaining why the user should sign in: it keeps their
/// financial data safe. Styled like the profile card (primary gradient with
/// on-primary text).
///
/// It starts collapsed to its title; that choice is not saved. Tapping the
/// collapsed card opens it, tapping the open card goes to the login screen,
/// and the chevron opens or closes it.
class ProfileSignInReminder extends StatefulWidget {
  const ProfileSignInReminder({
    super.key,
    required this.onDismiss,
    required this.onTap,
  });

  final VoidCallback onDismiss;
  final VoidCallback onTap;

  @override
  State<ProfileSignInReminder> createState() => _ProfileSignInReminderState();
}

class _ProfileSignInReminderState extends State<ProfileSignInReminder> {
  bool _hasExpanded = false;

  void _toggle() => setState(() => _hasExpanded = !_hasExpanded);

  @override
  Widget build(BuildContext context) {
    final scheme = context.ccColorScheme;
    final motion = CcMotionTheme.of(context);

    return GestureDetector(
      onTap: _hasExpanded ? widget.onTap : _toggle,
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
          boxShadow: context.themedShadow(
            const CcShadowToken(opacity: 0.2, blur: 10, offset: Offset(0, 4)),
            color: scheme.primary,
          ),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _buildHeader(context),
            AnimatedSize(
              duration: motion.medium,
              curve: motion.curve,
              alignment: Alignment.topCenter,
              child: _hasExpanded
                  ? _buildDetails(context)
                  : const SizedBox(width: double.infinity),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    final scheme = context.ccColorScheme;
    final localizations = MaterialLocalizations.of(context);

    return Row(
      children: [
        Expanded(
          child: CcText(
            el.tr(PrjLocaleKeys.profile_sign_in_reminder_title),
            maxLines: 2,
            textStyle: context.ccTextTheme.titleSmall?.copyWith(
              fontWeight: CcTypographyParams.bold,
              color: scheme.onPrimary,
            ),
          ),
        ),
        _buildButton(
          context,
          icon: _hasExpanded
              ? Icons.keyboard_arrow_up_rounded
              : Icons.keyboard_arrow_down_rounded,
          tooltip: _hasExpanded
              ? localizations.expandedIconTapHint
              : localizations.collapsedIconTapHint,
          onPressed: _toggle,
        ),
        _buildButton(
          context,
          icon: Icons.close_rounded,
          tooltip: localizations.closeButtonTooltip,
          onPressed: widget.onDismiss,
        ),
      ],
    );
  }

  Widget _buildButton(
    BuildContext context, {
    required IconData icon,
    required String tooltip,
    required VoidCallback onPressed,
  }) {
    return IconButton(
      onPressed: onPressed,
      tooltip: tooltip,
      icon: CcPackIcon(icon),
      iconSize: context.respIconSize(baseSize: 18),
      color: context.ccColorScheme.onPrimary.withValues(alpha: 0.85),
      visualDensity: VisualDensity.compact,
    );
  }

  Widget _buildDetails(BuildContext context) {
    final scheme = context.ccColorScheme;

    return Padding(
      padding: EdgeInsets.only(
        right: context.respPadding(CcPaddingParams.SPACE_LG),
        bottom: context.respPadding(CcPaddingParams.SPACE_XS),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CcText(
            el.tr(PrjLocaleKeys.profile_sign_in_reminder_body),
            maxLines: 4,
            textStyle: context.ccTextTheme.bodySmall?.copyWith(
              color: scheme.onPrimary.withValues(alpha: 0.85),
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
    );
  }
}
