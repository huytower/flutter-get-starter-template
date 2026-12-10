import 'package:auto_route/auto_route.dart';
import 'package:cc_bridge/export_cc_bridge.dart';
import 'package:flutter/material.dart';

import '../../../../core/navigation/domain_router.gr.dart';
import '../../domain/entities/comment_entity.dart';

class CommentCard extends StatelessWidget {
  final CommentEntity comment;

  const CommentCard({super.key, required this.comment});

  @override
  Widget build(BuildContext context) {
    return CcBouncing(
      onTap: () => context.pushRoute(CommentDetailRoute(comment: comment)),
      borderRadius: CcWidgetHelper.getBorderRoundedLG(context),
      child: Container(
        height: context.respDim(160),
        margin: EdgeInsets.symmetric(
          horizontal: context.respPadding(CcPaddingParams.PAGE_XS),
          vertical: context.respPadding(CcPaddingParams.SPACE_SM),
        ),
        padding: EdgeInsets.all(context.respPadding(CcPaddingParams.SPACE_LG)),
        decoration: BoxDecoration(
          color: context.ccColorScheme.surface,
          borderRadius: CcWidgetHelper.getBorderRoundedLG(context),
          boxShadow: CcWidgetHelper.getBoxShadows(context),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            CcText(
              comment.name,
              textStyle: context.ccTextTheme.titleMedium?.copyWith(
                fontWeight: CcTypographyParams.bold,
                color: context.ccColorScheme.primary,
              ),
            ),
            const CcSpaceXS(),
            CcText(
              comment.email,
              textStyle: context.ccTextTheme.bodySmall?.copyWith(
                color: context.ccColorScheme.onSurfaceVariant,
              ),
            ),
            const CcSpaceSM(),
            Expanded(
              child: CcText(
                comment.body,
                textStyle: context.ccTextTheme.bodyMedium?.copyWith(),
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
