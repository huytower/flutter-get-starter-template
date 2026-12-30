import 'package:flutter/material.dart';
import 'package:lottie/lottie.dart';

/// Decorative motion never holds up completion of the underlying operation.
class AccountCleanupArt extends StatefulWidget {
  const AccountCleanupArt({
    super.key,
    required this.completedSteps,
    this.hasFailed = false,
  });
  static const asset = 'assets/lottie/account_cleanup.json';
  final int completedSteps;
  final bool hasFailed;

  @override
  State<AccountCleanupArt> createState() => _AccountCleanupArtState();
}

class _AccountCleanupArtState extends State<AccountCleanupArt>
    with SingleTickerProviderStateMixin {
  late final _animation = AnimationController(vsync: this);
  double _loadingEnd = 1;
  Duration? _loadingDuration;
  bool _hasReducedMotion = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _hasReducedMotion = MediaQuery.disableAnimationsOf(context);
    _updatePlayback();
  }

  @override
  void didUpdateWidget(AccountCleanupArt oldWidget) {
    super.didUpdateWidget(oldWidget);
    if ((oldWidget.completedSteps >= 3) != (widget.completedSteps >= 3) ||
        oldWidget.hasFailed != widget.hasFailed) {
      _updatePlayback();
    }
  }

  void _onLoaded(LottieComposition composition) {
    if (!mounted) return;
    final loading = composition.markers.singleWhere(
      (marker) => marker.name == 'loading',
    );
    _loadingEnd = loading.end;
    _loadingDuration = Duration(
      microseconds: (composition.duration.inMicroseconds * _loadingEnd).round(),
    );
    _animation.duration = composition.duration;
    _updatePlayback();
  }

  void _updatePlayback() {
    _animation.stop();
    if (widget.completedSteps >= 3) {
      _animation.value = 1;
    } else if (_hasReducedMotion) {
      _animation.value = 0;
    } else if (!widget.hasFailed && _loadingDuration != null) {
      _animation.repeat(max: _loadingEnd, period: _loadingDuration);
    }
  }

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: Lottie.asset(
      AccountCleanupArt.asset,
      bundle: DefaultAssetBundle.of(context),
      controller: _animation,
      onLoaded: _onLoaded,
      fit: BoxFit.contain,
      frameRate: FrameRate.composition,
      backgroundLoading: true,
      errorBuilder: (_, _, _) => const SizedBox.shrink(),
    ),
  );

  @override
  void dispose() {
    _animation.dispose();
    super.dispose();
  }
}
