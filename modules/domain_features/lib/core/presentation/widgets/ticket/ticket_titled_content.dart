import 'package:cc_sdk_ui/export_cc_sdk_ui.dart';
import 'package:flutter/material.dart';

import 'peeking_title_ticket.dart';

/// [child] named by a [PeekingTitleTicket] in front of it, at the right edge.
class TicketTitledContent extends StatelessWidget {
  const TicketTitledContent({
    super.key,
    required this.title,
    required this.child,
    this.endOutset = 0,
  });

  final String title;
  final Widget child;

  /// See [PeekingTitleTicket.endOutset].
  final double endOutset;

  @override
  Widget build(BuildContext context) {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        // Full width, and never lower than the ticket in front of it.
        ConstrainedBox(
          constraints: BoxConstraints(
            minWidth: double.infinity,
            minHeight: context.respDim(56),
          ),
          child: child,
        ),
        Positioned(
          top: 0,
          bottom: 0,
          right: 0,
          child: Center(
            widthFactor: 1,
            child: PeekingTitleTicket(title: title, endOutset: endOutset),
          ),
        ),
      ],
    );
  }
}
