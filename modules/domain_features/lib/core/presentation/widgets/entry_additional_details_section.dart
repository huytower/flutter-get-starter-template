import 'package:cc_sdk_ui/export_cc_sdk_ui.dart';
import 'package:easy_localization/easy_localization.dart' as el;
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:message/export_message.dart';

import 'entry_details_fields.dart';
import 'entry_details_sheet.dart';
import 'ticket/peeking_title_ticket.dart';

/// The date and note of an entry form: a "More details" ticket that opens them
/// in a bottom sheet, or the fields themselves when the form has room
/// ([hasInlineContent]).
class EntryAdditionalDetailsSection extends StatefulWidget {
  const EntryAdditionalDetailsSection({
    super.key,
    required this.date,
    required this.onDateSelected,
    this.onCalendarTap,
    required this.noteController,
    this.onNoteTap,
    required this.activeColor,
    this.hasInlineContent = false,
    this.hideDate = false,
    this.extra,
    this.hasExtraFirst = false,
  });

  final Rx<DateTime> date;
  final ValueChanged<DateTime> onDateSelected;
  final Future<void> Function()? onCalendarTap;
  final TextEditingController noteController;
  final VoidCallback? onNoteTap;
  final Color activeColor;
  final bool hasInlineContent;
  final bool hideDate;

  /// See [EntryDetailsFields.extra].
  final Widget? extra;

  /// See [EntryDetailsFields.hasExtraFirst].
  final bool hasExtraFirst;

  @override
  State<EntryAdditionalDetailsSection> createState() =>
      _EntryAdditionalDetailsSectionState();
}

class _EntryAdditionalDetailsSectionState
    extends State<EntryAdditionalDetailsSection> {
  /// The ticket stays pulled out while its sheet is open.
  bool _hasSheetOpen = false;

  EntryDetailsFields get _fields => EntryDetailsFields(
    date: widget.date,
    onDateSelected: widget.onDateSelected,
    onCalendarTap: widget.onCalendarTap,
    noteController: widget.noteController,
    onNoteTap: widget.onNoteTap,
    activeColor: widget.activeColor,
    hideDate: widget.hideDate,
    extra: widget.extra,
    hasExtraFirst: widget.hasExtraFirst,
  );

  Future<void> _openSheet() async {
    if (_hasSheetOpen) return;
    FocusScope.of(context).unfocus();
    setState(() => _hasSheetOpen = true);
    await EntryDetailsSheet.show(context, _fields);
    if (mounted) setState(() => _hasSheetOpen = false);
  }

  @override
  Widget build(BuildContext context) {
    if (widget.hasInlineContent) return _fields;
    return Align(
      alignment: Alignment.centerRight,
      // No taller than the ticket, whatever height the parent offers.
      heightFactor: 1,
      child: PeekingTitleTicket(
        title: el.tr(PrjLocaleKeys.transaction_more_details),
        onTap: _openSheet,
        hasPulledOut: _hasSheetOpen,
        // Tucks the ticket at the edge of the form card around this section.
        endOutset: context.respPadding(CcPaddingParams.SPACE_MD),
      ),
    );
  }
}
