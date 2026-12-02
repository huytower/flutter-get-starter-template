import 'package:cc_sdk_ui/export_cc_sdk_ui.dart';
import 'package:flutter/material.dart';
import 'package:theme/export_theme.dart';

/// A see-through title ticket tucked into the right edge of the space it is
/// given.
///
/// Mostly hidden by default so it covers little of what is behind it, and it
/// slides out while the pointer is over it. Without [onTap], a tap pulls it
/// out until the next tap on it or anywhere else. With [onTap], the tap is the
/// caller's action and [hasPulledOut] says whether it stays out.
class PeekingTitleTicket extends StatefulWidget {
  const PeekingTitleTicket({
    super.key,
    required this.title,
    this.onTap,
    this.hasPulledOut = false,
    this.endOutset = 0,
  });

  final String title;
  final VoidCallback? onTap;

  /// Only read when [onTap] is set.
  final bool hasPulledOut;

  /// How far past the right edge of its space the ticket is tucked, e.g. the
  /// padding of the card around it, so it hides at the card's edge.
  final double endOutset;

  /// Share of the ticket's width on screen when tucked away and when out.
  static const double collapsedVisibleShare = 0.3;
  static const double expandedVisibleShare = 0.8;

  /// Fainter while tucked away, so what it covers still reads; solid when
  /// pulled out.
  static const double collapsedOpacity = 0.45;
  static const double expandedOpacity = 0.95;

  @override
  State<PeekingTitleTicket> createState() => _PeekingTitleTicketState();
}

class _PeekingTitleTicketState extends State<PeekingTitleTicket> {
  bool _hasHover = false;
  bool _hasPinned = false;

  void _collapse() {
    if (_hasPinned) setState(() => _hasPinned = false);
  }

  @override
  Widget build(BuildContext context) {
    final onTap = widget.onTap;
    final hasStayedOut = onTap == null ? _hasPinned : widget.hasPulledOut;
    final visibleShare = _hasHover || hasStayedOut
        ? PeekingTitleTicket.expandedVisibleShare
        : PeekingTitleTicket.collapsedVisibleShare;

    // Cuts off the part pushed past the right edge; the padding leaves room
    // for the shadow on the other sides.
    return Transform.translate(
      offset: Offset(widget.endOutset, 0),
      child: ClipRect(
        child: Padding(
          padding: EdgeInsets.only(
            left: context.respPadding(CcPaddingParams.SPACE_SM),
            top: context.respPadding(CcPaddingParams.SPACE_SM),
            bottom: context.respPadding(CcPaddingParams.SPACE_SM),
          ),
          child: AnimatedSlide(
            offset: Offset(1 - visibleShare, 0),
            duration: const Duration(milliseconds: 220),
            curve: Curves.easeOutCubic,
            child: TapRegion(
              onTapOutside: (_) => _collapse(),
              child: MouseRegion(
                cursor: SystemMouseCursors.click,
                onEnter: (_) => setState(() => _hasHover = true),
                onExit: (_) => setState(() => _hasHover = false),
                child: GestureDetector(
                  onTap:
                      onTap ?? () => setState(() => _hasPinned = !_hasPinned),
                  child: AnimatedOpacity(
                    duration: const Duration(milliseconds: 220),
                    opacity:
                        visibleShare == PeekingTitleTicket.collapsedVisibleShare
                        ? PeekingTitleTicket.collapsedOpacity
                        : PeekingTitleTicket.expandedOpacity,
                    child: CcTicketLabel(
                      backgroundColor: PrjColors.titleTicket,
                      foregroundColor: PrjColors.onTitleTicket,
                      child: Text(widget.title),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
