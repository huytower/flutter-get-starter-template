import 'package:cc_bridge/export_cc_bridge.dart' hide getIt;
import 'package:easy_localization/easy_localization.dart' as el;
import 'package:flutter/material.dart';
import 'package:message/export_message.dart';

/// The name and sign-in method lines of the profile card: edit the name, or
/// link an email / phone number when the user has none.
class ProfileUserInfo extends StatelessWidget {
  const ProfileUserInfo({
    super.key,
    required this.user,
    this.onEditName,
    this.onLinkAccount,
    this.onLinkPhone,
  });

  final CcUserEntity? user;
  final VoidCallback? onEditName;
  final VoidCallback? onLinkAccount;
  final VoidCallback? onLinkPhone;

  @override
  Widget build(BuildContext context) {
    final fullName = _getFullName();
    final email = user?.email ?? '';
    final phoneNumber = user?.phoneNumber ?? '';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        // Full Name row with Edit icon
        _buildFullNameRow(context, fullName: fullName, onEdit: onEditName),
        const CcSpaceXS(),
        // Only show one authentication method: prioritize Email, then Phone.
        // If neither exists (Guest), show both as link targets.
        if (email.isNotEmpty)
          _buildEmailRow(context, email: email, onLink: onLinkAccount)
        else if (phoneNumber.isNotEmpty)
          _buildPhoneNumberRow(
            context,
            phoneNumber: phoneNumber,
            onLink: onLinkPhone,
          )
        else ...[
          _buildEmailRow(context, email: email, onLink: onLinkAccount),
          const CcSpaceXS(),
          _buildPhoneNumberRow(
            context,
            phoneNumber: phoneNumber,
            onLink: onLinkPhone,
          ),
        ],
      ],
    );
  }

  /// Apple "Hide My Email" addresses are random strings that mean nothing to
  /// the user, so a localized label is shown instead of the raw address.
  bool _hasApplePrivateRelay(String email) =>
      email.toLowerCase().endsWith('@privaterelay.appleid.com');

  String _getFullName() {
    if (user == null) return '';
    final parts = [
      user!.firstName,
      user!.lastName,
    ].whereType<String>().where((s) => s.isNotEmpty).join(' ');
    return parts;
  }

  Widget _buildFullNameRow(
    BuildContext context, {
    required String fullName,
    VoidCallback? onEdit,
  }) {
    // Signed in but no name (Apple sends the name only on the first
    // authorization, so a returning Apple user has none): show a neutral
    // account label and no pencil. A "Not set" label plus an edit icon reads
    // as a required step (Sign in with Apple guideline: don't ask for
    // information the sign-in already provided). Editing stays available by
    // tapping the label itself.
    final signedInWithoutName = fullName.isEmpty && user != null;
    if (signedInWithoutName) {
      return CcBouncing(
        onTap: onEdit,
        child: CcText(
          el.tr(PrjLocaleKeys.profile_default_account_name),
          textStyle: context.ccTextTheme.bodySmall?.copyWith(
            color: context.ccColorScheme.onPrimary.withOpacity(0.85),
          ),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
      );
    }
    return Row(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Guest (not signed in): neutral state, never a prompt.
        Flexible(
          child: CcText(
            fullName.isEmpty ? el.tr(PrjLocaleKeys.common_not_set) : fullName,
            textStyle: context.ccTextTheme.bodySmall?.copyWith(
              color: context.ccColorScheme.onPrimary.withOpacity(
                fullName.isEmpty ? 0.5 : 0.85,
              ),
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
        const CcSpaceSM(),
        CcBouncing(
          onTap: onEdit,
          child: CcPackIcon(
            Icons.edit_rounded,
            size: context.respIconSize(baseSize: 20),
            color: context.ccColorScheme.onPrimary.withOpacity(0.85),
          ),
        ),
      ],
    );
  }

  Widget _buildEmailRow(
    BuildContext context, {
    required String email,
    VoidCallback? onLink,
  }) {
    final hasEmpty = email.isEmpty;
    return CcBouncing(
      onTap: hasEmpty ? onLink : null,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Flexible(
            child: CcText(
              hasEmpty
                  ? 'Email'
                  : _hasApplePrivateRelay(email)
                  ? el.tr(PrjLocaleKeys.profile_apple_private_email)
                  : email,
              textStyle: context.ccTextTheme.bodySmall?.copyWith(
                color: context.ccColorScheme.onPrimary.withOpacity(
                  hasEmpty ? 0.5 : 0.85,
                ),
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          if (onLink != null && hasEmpty) ...[
            const CcSpaceSM(),
            CcPackIcon(
              Icons.link_rounded,
              size: context.respIconSize(baseSize: 20),
              color: context.ccColorScheme.onPrimary.withOpacity(0.85),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildPhoneNumberRow(
    BuildContext context, {
    required String phoneNumber,
    VoidCallback? onLink,
  }) {
    final hasEmpty = phoneNumber.isEmpty;
    return CcBouncing(
      onTap: hasEmpty ? onLink : null,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Flexible(
            child: CcText(
              hasEmpty ? el.tr(PrjLocaleKeys.auth_phone_number) : phoneNumber,
              textStyle: context.ccTextTheme.bodySmall?.copyWith(
                color: context.ccColorScheme.onPrimary.withOpacity(
                  hasEmpty ? 0.5 : 0.85,
                ),
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          if (onLink != null && hasEmpty) ...[
            const CcSpaceSM(),
            CcPackIcon(
              Icons.link_rounded,
              size: context.respIconSize(baseSize: 20),
              color: context.ccColorScheme.onPrimary.withOpacity(0.85),
            ),
          ],
        ],
      ),
    );
  }
}
