import 'dart:async';

import 'package:cc_sdk_ui/export_cc_sdk_ui.dart';
import 'package:easy_localization/easy_localization.dart' as el;
import 'package:flutter/material.dart';
import 'package:lottie/lottie.dart';
import 'package:message/export_message.dart';
import 'package:theme/export_theme.dart';

/// A short walkthrough shown before handing the task to its existing flow.
class ProfileTaskGuideSheet extends StatefulWidget {
  const ProfileTaskGuideSheet._(this.asset, this.titleKey, this.descriptionKey);

  static const double _touchTarget = 44;

  static ProfileTaskGuideSheet? forTask(String taskId) => switch (taskId) {
    'first_transaction' => const ProfileTaskGuideSheet._(
      'assets/lottie/first_expense_guide.json',
      PrjLocaleKeys.guideline_task_first_transaction,
      PrjLocaleKeys.guideline_guide_first_expense,
    ),
    'investment' => const ProfileTaskGuideSheet._(
      'assets/lottie/first_investment_guide.json',
      PrjLocaleKeys.guideline_task_investment,
      PrjLocaleKeys.guideline_guide_first_investment,
    ),
    'liability' => const ProfileTaskGuideSheet._(
      'assets/lottie/first_liability_guide.json',
      PrjLocaleKeys.guideline_task_liability,
      PrjLocaleKeys.guideline_guide_first_liability,
    ),
    _ => null,
  };

  final String asset;
  final String titleKey;
  final String descriptionKey;

  @override
  State<ProfileTaskGuideSheet> createState() => _ProfileTaskGuideSheetState();
}

class _ProfileTaskGuideSheetState extends State<ProfileTaskGuideSheet>
    with SingleTickerProviderStateMixin {
  late final AnimationController _animation = AnimationController(vsync: this)
    ..addStatusListener(_onAnimationStatus);
  Timer? _replay;
  int _completedPlays = 0;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _replay?.cancel();
      _animation.stop();
    }
  }

  void _onAnimationStatus(AnimationStatus status) {
    if (status != AnimationStatus.completed) return;
    _completedPlays++;
    if (_completedPlays < 3 && !MediaQuery.disableAnimationsOf(context)) {
      _replay = Timer(const Duration(seconds: 1), () {
        if (mounted && !MediaQuery.disableAnimationsOf(context)) {
          _animation.forward(from: 0);
        }
      });
    }
  }

  void _onLoaded(LottieComposition composition) {
    _animation.duration = composition.duration;
    if (!MediaQuery.disableAnimationsOf(context)) _animation.forward();
  }

  @override
  void dispose() {
    _replay?.cancel();
    _animation.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = context.ccColorScheme;
    final radius = context.brDialog;
    final hasShortWindow =
        context.windowHeightClass == CcWindowHeightClass.compact;
    final bottomInset =
        CcSheetFlushBottom.insetOf(context) ??
        MediaQuery.paddingOf(context).bottom;

    return Padding(
      padding: EdgeInsets.only(
        top: context.respDim(
          hasShortWindow ? CcPaddingParams.SPACE_SM : CcPaddingParams.SPACE_XL,
        ),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.only(
          topLeft: radius.topLeft,
          topRight: radius.topRight,
        ),
        child: Material(
          color: scheme.surface,
          child: Column(
            children: [
              Expanded(child: _buildAnimation(context)),
              Padding(
                padding: EdgeInsets.symmetric(
                  horizontal: context.respDim(CcPaddingParams.PAGE_MD),
                  vertical: context.respDim(CcPaddingParams.SPACE_MD),
                ),
                child: _buildActions(context),
              ),
              SizedBox(height: bottomInset),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildAnimation(BuildContext context) {
    final scheme = context.ccColorScheme;
    final inset = context.respDim(CcPaddingParams.SPACE_SM);
    return ColoredBox(
      color: scheme.surfaceContainerLow,
      child: Stack(
        fit: StackFit.expand,
        children: [
          ExcludeSemantics(
            child: Lottie.asset(
              widget.asset,
              controller: _animation,
              onLoaded: _onLoaded,
              fit: BoxFit.contain,
              repeat: false,
              animate: !MediaQuery.disableAnimationsOf(context),
              backgroundLoading: true,
              errorBuilder: (_, _, _) => const SizedBox.shrink(),
            ),
          ),
          PositionedDirectional(
            start: inset,
            top: inset,
            child: Tooltip(
              message: MaterialLocalizations.of(context).closeButtonTooltip,
              child: Semantics(
                button: true,
                child: CcCloseButton.simple(
                  width: ProfileTaskGuideSheet._touchTarget,
                  height: ProfileTaskGuideSheet._touchTarget,
                  backgroundColor: scheme.surface,
                  onTap: () => _dismiss(context),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildActions(BuildContext context) {
    final scheme = context.ccColorScheme;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          header: true,
          child: Text(
            el.tr(widget.titleKey),
            style: context.ccTextTheme.titleMedium?.copyWith(
              fontWeight: context.popWeight(CcTypographyParams.bold),
            ),
          ),
        ),
        const CcSpaceXS(),
        Text(
          el.tr(widget.descriptionKey),
          style: context.ccTextTheme.bodySmall?.copyWith(
            color: scheme.onSurfaceVariant,
          ),
        ),
        const CcSpaceSM(),
        FilledButton(
          style: FilledButton.styleFrom(
            backgroundColor: context.expenseAccent,
            foregroundColor: scheme.onPrimary,
            minimumSize: const Size(0, ProfileTaskGuideSheet._touchTarget),
            shape: RoundedRectangleBorder(borderRadius: context.brPill),
            textStyle: context.ccTextTheme.labelLarge,
            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
          ),
          onPressed: () => _dismiss(context, confirmed: true),
          child: Text(el.tr(PrjLocaleKeys.guideline_task_action)),
        ),
      ],
    );
  }

  void _dismiss(BuildContext context, {bool? confirmed}) {
    if (ModalRoute.isCurrentOf(context) == true) {
      Navigator.of(context).pop(confirmed);
    }
  }
}
