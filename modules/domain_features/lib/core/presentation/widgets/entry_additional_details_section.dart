import 'package:cc_sdk_ui/export_cc_sdk_ui.dart';
import 'package:easy_localization/easy_localization.dart' as el;
import 'package:flutter/material.dart';
import 'package:message/export_message.dart';

import 'ticket/peeking_title_ticket.dart';

class EntryAdditionalDetailsSection extends StatelessWidget {
  final bool hasExpanded;
  final VoidCallback? onToggle;
  final DateTime selectedDate;
  final ValueChanged<DateTime> onDateSelected;
  final Future<void> Function()? onCalendarTap;
  final TextEditingController noteController;
  final VoidCallback? onNoteTap;
  final Color activeColor;
  final bool hideDate;

  const EntryAdditionalDetailsSection({
    super.key,
    required this.hasExpanded,
    this.onToggle,
    required this.selectedDate,
    required this.onDateSelected,
    this.onCalendarTap,
    required this.noteController,
    this.onNoteTap,
    required this.activeColor,
    this.hideDate = false,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (onToggle != null) _buildMoreDetailsToggle(context),
        if (hasExpanded) _buildExpandedContent(context),
      ],
    );
  }

  Widget _buildMoreDetailsToggle(BuildContext context) {
    return Align(
      alignment: Alignment.centerRight,
      child: PeekingTitleTicket(
        title: el.tr(PrjLocaleKeys.transaction_more_details),
        onTap: onToggle,
        hasPulledOut: hasExpanded,
        // Tucks the ticket at the edge of the form card around this section.
        endOutset: context.respPadding(CcPaddingParams.SPACE_MD),
      ),
    );
  }

  Widget _buildExpandedContent(BuildContext context) {
    return Column(
      children: [
        if (!hideDate) ...[
          CcQuickDateRow(
            label: el.tr(PrjLocaleKeys.transaction_time),
            todayLabel: el.tr(PrjLocaleKeys.transaction_today),
            yesterdayLabel: el.tr(PrjLocaleKeys.transaction_yesterday),
            selectedDate: selectedDate,
            onDateSelected: onDateSelected,
            onCalendarTap: onCalendarTap,
            activeColor: activeColor,
          ),
          const CcSpaceSM(),
        ],
        _buildNoteField(context),
      ],
    );
  }

  Widget _buildNoteField(BuildContext context) {
    final scheme = context.ccColorScheme;

    return CcNoteInputField(
      controller: noteController,
      hintText: el.tr(PrjLocaleKeys.transaction_note_hint),
      maxLines: 3,
      onTap: onNoteTap,
      color: scheme.surfaceVariant.withAlpha(80),
      borderColor: scheme.outlineVariant.withAlpha(10),
      height: context.respDim(45),
      margin: EdgeInsets.zero,
    );
  }
}
