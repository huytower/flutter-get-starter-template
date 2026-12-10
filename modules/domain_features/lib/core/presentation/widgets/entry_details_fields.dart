import 'package:cc_sdk_ui/export_cc_sdk_ui.dart';
import 'package:easy_localization/easy_localization.dart' as el;
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:message/export_message.dart';

/// The extra fields of an entry: its date, [extra] and its note. Follows [date] and
/// [noteController] by itself, so it stays current in a sheet over the form.
class EntryDetailsFields extends StatelessWidget {
  const EntryDetailsFields({
    super.key,
    required this.date,
    required this.onDateSelected,
    this.onCalendarTap,
    required this.noteController,
    this.onNoteTap,
    required this.activeColor,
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
  final bool hideDate;

  /// A form's own field, between the date and the note.
  final Widget? extra;

  /// Puts [extra] above the date row instead of below it.
  final bool hasExtraFirst;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (hasExtraFirst && extra != null) ...[extra!, const CcSpaceSM()],
        if (!hideDate) ...[
          const CcSpaceSM(),
          Obx(() => _buildDateRow(date.value)),
          const CcSpaceSM(),
        ],
        if (!hasExtraFirst && extra != null) ...[extra!, const CcSpaceSM()],
        // Rebuilt on typing: the copy and clear buttons depend on the text.
        ValueListenableBuilder(
          valueListenable: noteController,
          builder: (context, _, _) => _buildNoteField(context),
        ),
      ],
    );
  }

  Widget _buildDateRow(DateTime selectedDate) {
    return CcQuickDateRow(
      label: el.tr(PrjLocaleKeys.transaction_time),
      todayLabel: el.tr(PrjLocaleKeys.transaction_today),
      yesterdayLabel: el.tr(PrjLocaleKeys.transaction_yesterday),
      selectedDate: selectedDate,
      onDateSelected: onDateSelected,
      onCalendarTap: onCalendarTap,
      activeColor: activeColor,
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
