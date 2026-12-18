import 'package:cc_sdk_ui/export_cc_sdk_ui.dart';
import 'package:flutter/material.dart';

class CcAssistantPulseDots extends StatefulWidget {
  const CcAssistantPulseDots({super.key, this.dotSize = 12, this.colors})
    : assert(colors == null || colors.length > 0);

  final double dotSize;
  final List<Color>? colors;

  @override
  State<CcAssistantPulseDots> createState() => _CcAssistantPulseDotsState();
}

class _CcAssistantPulseDotsState extends State<CcAssistantPulseDots>
    with SingleTickerProviderStateMixin {
  late final _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1200),
  );
  late final _scales = List.generate(
    3,
    (index) =>
        TweenSequence<double>([
          TweenSequenceItem(tween: Tween(begin: 0.6, end: 1.2), weight: 50),
          TweenSequenceItem(tween: Tween(begin: 1.2, end: 0.6), weight: 50),
        ]).animate(
          _controller.drive(
            CurveTween(
              curve: Interval(
                index * 0.2,
                0.6 + index * 0.2,
                curve: Curves.easeInOut,
              ),
            ),
          ),
        ),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _controller.stop();
      _controller.value = 0;
    } else if (!_controller.isAnimating) {
      _controller.repeat();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final status = context.ccStatusColors;
    final colors =
        widget.colors ?? [status.error, status.warning, status.success];
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var index = 0; index < 3; index++) ...[
          if (index > 0) const CcSpaceSM(),
          ScaleTransition(
            scale: _scales[index],
            child: Container(
              width: context.respDim(widget.dotSize),
              height: context.respDim(widget.dotSize),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: colors[index * (colors.length - 1) ~/ 2],
              ),
            ),
          ),
        ],
      ],
    );
  }
}
