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
///
/// With [trailing] (actions after the title), the ticket comes out all the
/// way but its end stub, so those actions are on screen; while it is tucked
/// away they ignore taps, and the first tap only pulls the ticket out.
class PeekingTitleTicket extends StatefulWidget {
  const PeekingTitleTicket({
    super.key,
    required this.title,
    this.trailing,
    this.onTap,
    this.hasPulledOut = false,
    this.endOutset = 0,
    this.minWidth = 0,
  });

  final String title;

  /// Shown after [title], inside the ticket; usually tappable actions.
  final Widget? trailing;

  final VoidCallback? onTap;

  /// Only read when [onTap] is set.
  final bool hasPulledOut;

  /// How far past the right edge of its space the ticket is tucked, e.g. the
  /// padding of the card around it, so it hides at the card's edge.
  final double endOutset;

  /// The least width of the ticket's content, scaled with `respDim`, so
  /// sibling tickets with titles of different lengths show the same width.
  final double minWidth;

  /// The shared width of the section tickets on the allocation page.
  static const double sectionWidth = 250;

  /// Share of the ticket's width on screen when tucked away and when out.
  static const double collapsedVisibleShare = 0.3;
  static const double expandedVisibleShare = 0.8;

  /// Fainter while tucked away, so what it covers still reads; solid when
  /// pulled out.
  static const double collapsedOpacity = 0.45;
  static const double expandedOpacity = 0.95;

  /// Width of the ticket's end stub (the part after its second perforation,
  /// `CcTicketLabel`'s end inset), kept tucked away when a ticket with
  /// [trailing] is out. Scaled with `respDim`.
  static const double endStubWidth = 26;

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
    final hasOut = _hasHover || hasStayedOut;
    final trailing = widget.trailing;
    final double visibleShare;
    if (!hasOut) {
      visibleShare = PeekingTitleTicket.collapsedVisibleShare;
    } else {
      visibleShare = trailing == null
          ? PeekingTitleTicket.expandedVisibleShare
          : 1;
    }
    // A ticket with actions comes out whole, then hides only its end stub.
    final stubTuck = trailing != null && hasOut
        ? context.respDim(PeekingTitleTicket.endStubWidth)
        : 0.0;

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
          child: TweenAnimationBuilder<double>(
            tween: Tween<double>(end: stubTuck),
            duration: const Duration(milliseconds: 220),
            curve: Curves.easeOutCubic,
            builder: (context, dx, child) =>
                Transform.translate(offset: Offset(dx, 0), child: child),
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
                      opacity: hasOut
                          ? PeekingTitleTicket.expandedOpacity
                          : PeekingTitleTicket.collapsedOpacity,
                      child: CcTicketLabel(
                        backgroundColor: context.ccColorScheme.titleTicket,
                        foregroundColor: context.ccColorScheme.onTitleTicket,
                        child: ConstrainedBox(
                          constraints: BoxConstraints(
                            minWidth: context.respDim(widget.minWidth),
                          ),
                          child: trailing == null
                              ? Text(widget.title)
                              : Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Text(widget.title),
                                    IgnorePointer(
                                      ignoring: !hasOut,
                                      child: trailing,
                                    ),
                                  ],
                                ),
                        ),
                      ),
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
