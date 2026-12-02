import 'package:cc_sdk_ui/export_cc_sdk_ui.dart';
import 'package:flutter/material.dart';

/// The tail of an entry form: the [details] (the "More details" ticket) and
/// the [submit] button.
///
/// On a flip phone cover the ticket would only add an empty row, so it is laid
/// over the trailing side of the button's row instead (a [Stack]): the button
/// moves up, and the ticket still tucks at the card's edge, in line with the
/// other tickets of the form. Everywhere else, and when the details are inline
/// fields ([hasTicket] false), they keep their own row above the button.
///
/// ```dart
/// EntrySubmitSection(details: detailsSection, submit: submitButton)
/// ```
class EntrySubmitSection extends StatelessWidget {
  const EntrySubmitSection({
    super.key,
    required this.details,
    required this.submit,
    this.hasTicket = true,
  });

  /// Wrapped in [CcContentPadding] by the caller when it is not a ticket.
  final Widget details;

  /// Padded here to stay clear of the cover's status column.
  final Widget submit;

  /// False when [details] are fields rather than a ticket: they need a row.
  final bool hasTicket;

  /// Height of the overlay row, as tall as a ticket.
  static const double ticketRowHeight = 56;

  @override
  Widget build(BuildContext context) {
    final hasOverlay = hasTicket && CcSideSafeArea.coverEndInsetOf(context) > 0;
    if (!hasOverlay) {
      return Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          details,
          const CcSpaceSM(),
          CcContentPadding(child: submit),
        ],
      );
    }
    return ConstrainedBox(
      constraints: BoxConstraints(minHeight: context.respDim(ticketRowHeight)),
      // The ticket's tucked end sticks out of the row: do not clip it.
      child: Stack(
        alignment: Alignment.center,
        clipBehavior: Clip.none,
        children: [
          CcContentPadding(child: submit),
          Positioned(top: 0, bottom: 0, right: 0, child: details),
        ],
      ),
    );
  }
}
