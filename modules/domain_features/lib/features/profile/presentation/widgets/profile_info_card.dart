import 'package:cc_bridge/export_cc_bridge.dart' hide getIt;
import 'package:domain_features/core/domain/entities/user_level_status_entity.dart';
import 'package:easy_localization/easy_localization.dart' as el;
import 'package:flutter/material.dart';
import 'package:message/export_message.dart';

import '../../../firestore/financial_data_sync_service.dart';
import 'profile_sync_status_icon.dart';
import 'profile_user_info.dart';

class ProfileInfoCard extends StatelessWidget {
  final CcUserEntity? user;
  final int level;
  final int daysToNextAudit;
  final UserLevelStatusEntity levelStatus;
  final FinancialDataSyncService syncService;
  final VoidCallback? onTap;
  final VoidCallback? onEditName;
  final VoidCallback? onLinkAccount;
  final VoidCallback? onAvatarTap;
  final VoidCallback? onLinkPhone;
  final bool hasImmersive;

  const ProfileInfoCard({
    super.key,
    required this.user,
    required this.level,
    required this.daysToNextAudit,
    required this.levelStatus,
    required this.syncService,
    this.onTap,
    this.onEditName,
    this.onLinkAccount,
    this.onAvatarTap,
    this.onLinkPhone,
    this.hasImmersive = false,
  });

  @override
  Widget build(BuildContext context) {
    return CcBouncing(
      onTap: onTap,
      borderRadius: context.brLg,
      child: Container(
        width: double.infinity,
        decoration: hasImmersive
            ? null
            : BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    context.ccColorScheme.primary,
                    context.ccColorScheme.primaryContainer,
                  ],
                ),
                borderRadius: context.brLg,
                boxShadow: context.themedShadow(
                  const CcShadowToken(
                    opacity: 0.2,
                    blur: 10,
                    offset: Offset(0, 4),
                  ),
                  color: context.ccColorScheme.primary,
                ),
              ),
        child: CcSymmetricPadding(
          horizontal: CcPaddingParams.PAGE_SM,
          vertical: CcPaddingParams.SPACE_SM,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            mainAxisSize: MainAxisSize.min,
            children: [
              buildUserInfoRow(context),
              const CcSpaceXS(),
              _buildStatsRow(context),
            ],
          ),
        ),
      ),
    );
  }

  Row buildUserInfoRow(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      mainAxisAlignment: MainAxisAlignment.start,
      children: [
        // Round corner box icon with Level Badge
        Stack(
          clipBehavior: Clip.none,
          children: [
            buildUserAvatar(context),
            Positioned(
              right: context.respDim(-10),
              bottom: context.respDim(-10),
              child: _buildLevelBadge(context),
            ),
          ],
        ),
        const CcSpaceMD(),
        ProfileUserInfo(
          user: user,
          onEditName: onEditName,
          onLinkAccount: onLinkAccount,
          onLinkPhone: onLinkPhone,
        ),
      ],
    );
  }

  CcBouncing buildUserAvatar(BuildContext context) {
    return CcBouncing(
      onTap: onAvatarTap,
      borderRadius: context.brMd,
      child: Container(
        width: context.respDim(56),
        height: context.respDim(56),
        decoration: BoxDecoration(
          color: context.ccColorScheme.onPrimary,
          borderRadius: context.brMd,
        ),
        child: user?.avatarUrl != null
            ? ClipRRect(
                borderRadius: context.brMd,
                child: Image.network(
                  user!.avatarUrl!,
                  width: context.respDim(56),
                  height: context.respDim(56),
                  fit: BoxFit.cover,
                ),
              )
            : Center(
                child: CcIconToken(
                  Icons.person_rounded,
                  size: 30,
                  color: context.ccColorScheme.primary,
                ),
              ),
      ),
    );
  }

  Widget _buildStatsRow(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.max,
      mainAxisAlignment: MainAxisAlignment.end,
      children: [
        buildAuditDay(context),
        const CcSpaceXS(),
        ProfileSyncStatusIcon(syncService: syncService),
      ],
    );
  }

  Container buildAuditDay(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: context.respPadding(CcPaddingParams.SPACE_XS),
        vertical: context.respPadding(2),
      ),
      decoration: BoxDecoration(
        color: context.ccColorScheme.onPrimary.withOpacity(0.15),
        borderRadius: BorderRadius.circular(context.respDim(6)),
      ),
      child: _buildAuditDayCell(
        context,
        icon: Icons.access_time_rounded,
        label: el.tr(PrjLocaleKeys.profile_weekly_audit),
        value: el.tr(
          PrjLocaleKeys.profile_days_left,
          namedArgs: {'count': '$daysToNextAudit'},
        ),
        valueColor: context.ccColorScheme.onPrimary,
      ),
    );
  }

  Widget _buildAuditDayCell(
    BuildContext context, {
    required IconData icon,
    required String label,
    required String value,
    required Color valueColor,
    bool hasLocked = false,
  }) {
    final iconColor = hasLocked
        ? context.ccColorScheme.onPrimary.withOpacity(0.5)
        : context.ccColorScheme.onPrimary;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        CcPackIcon(
          icon,
          size: context.respIconSize(baseSize: 14),
          color: iconColor,
        ),
        // A style's artwork fills its icon box, so the gap has to clear it.
        const CcSpaceSM(),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            CcText(
              value,
              textStyle: context.ccTextTheme.labelSmall?.copyWith(
                color: valueColor,
                fontWeight: FontWeight.bold,
              ),
            ),
            CcText(
              label,
              textStyle: context.ccTextTheme.labelSmall?.copyWith(
                color: context.ccColorScheme.onPrimary.withOpacity(0.7),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildLevelBadge(BuildContext context) {
    final hasVip = levelStatus.hasVip;
    final assetPath = hasVip
        ? 'assets/icon/ic_yellow.webp'
        : 'assets/icon/ic_green.webp';

    return Image.asset(
      assetPath,
      width: context.respDim(32),
      height: context.respDim(32),
      fit: BoxFit.contain,
    );
  }
}
