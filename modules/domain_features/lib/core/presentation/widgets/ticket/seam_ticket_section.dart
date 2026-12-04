import 'package:cc_sdk_ui/export_cc_sdk_ui.dart';
import 'package:flutter/material.dart';

import 'peeking_title_ticket.dart';

/// A [hero] banner with a [body] under it, titled by one [PeekingTitleTicket]
/// that lies over the seam between the two instead of a title row of its own.
///
/// The ticket carries the [title] and the [actions] (the buttons that used to
/// sit on the title row), and is tucked at the right edge: it only covers the
/// banner's bottom padding and the top of the body, so the two stay
/// [CcPaddingParams.SPACE_SM] apart. It is tied to the bottom edge of [hero]
/// with a [LayerLink], wherever the body ends up, and painted in front of both.
///
/// ```dart
/// SeamTicketSection(
///   hero: banner,
///   body: list,
///   title: 'Wallets',
///   actions: Row(children: [addButton, seeAllButton]),
/// )
/// ```
class SeamTicketSection extends StatefulWidget {
  const SeamTicketSection({
    super.key,
    required this.hero,
    required this.body,
    required this.title,
    required this.actions,
    this.badge,
    this.hasHeroBleed = false,
  });

  /// Spans the full width; the ticket overlaps its bottom edge.
  final Widget hero;

  /// Under the [hero]; the ticket overlaps its top edge.
  final Widget body;

  final String title;

  /// Shown after the title, inside the ticket: they only react once the ticket
  /// is pulled out (see [PeekingTitleTicket.trailing]).
  final Widget actions;

  /// A hint (e.g. a guideline badge) on the part of the ticket that shows
  /// while it is tucked away; null for none.
  final Widget? badge;

  /// Lets the [hero] run to the screen edge on a flip phone cover instead of
  /// clearing its status column.
  final bool hasHeroBleed;

  @override
  State<SeamTicketSection> createState() => _SeamTicketSectionState();
}

class _SeamTicketSectionState extends State<SeamTicketSection> {
  final LayerLink _heroBottom = LayerLink();

  @override
  Widget build(BuildContext context) {
    final gap = context.respPadding(CcPaddingParams.SPACE_SM);

    return Stack(
      clipBehavior: Clip.none,
      children: [
        Column(
          mainAxisSize: MainAxisSize.min,
          // Stretched: the ticket lines up with the section's right edge.
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            CompositedTransformTarget(
              link: _heroBottom,
              // Clears a flip cover's status column; the ticket does not.
              child: widget.hasHeroBleed
                  ? widget.hero
                  : CcContentPadding(child: widget.hero),
            ),
            SizedBox(height: gap),
            widget.body,
          ],
        ),
        // Painted last, so it is in front of both the banner and the body;
        // centred on the gap between them, at the right edge.
        Positioned(
          top: 0,
          right: 0,
          child: CompositedTransformFollower(
            link: _heroBottom,
            showWhenUnlinked: false,
            targetAnchor: Alignment.bottomRight,
            followerAnchor: Alignment.centerRight,
            offset: Offset(0, gap / 2),
            child: _buildTicket(context),
          ),
        ),
      ],
    );
  }

  Widget _buildTicket(BuildContext context) {
    final ticket = PeekingTitleTicket(
      title: widget.title,
      trailing: widget.actions,
    );
    final badge = widget.badge;
    if (badge == null) return ticket;

    return Stack(
      clipBehavior: Clip.none,
      children: [
        ticket,
        Positioned(
          top: context.respPadding(CcPaddingParams.SPACE_XS),
          right: context.respDim(48),
          child: badge,
        ),
      ],
    );
  }
}
