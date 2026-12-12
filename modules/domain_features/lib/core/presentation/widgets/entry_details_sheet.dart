import 'package:cc_sdk_ui/export_cc_sdk_ui.dart';
import 'package:easy_localization/easy_localization.dart' as el;
import 'package:flutter/material.dart';
import 'package:message/export_message.dart';

import 'entry_details_fields.dart';

/// [EntryDetailsFields] in a bottom sheet, so the entry form stays short.
/// Changes apply as they are made; OK only closes the sheet.
class EntryDetailsSheet extends StatefulWidget {
  const EntryDetailsSheet({
    super.key,
    required this.fields,
    required this.owner,
    required this.initialNote,
  });

  final EntryDetailsFields fields;
  final BuildContext owner;
  final String initialNote;

  static Future<void> show(BuildContext context, EntryDetailsFields fields) {
    final initialNote = fields.noteController.text;
    return CcAdaptiveBottomSheet.show<void>(
      context: context,
      builder: (_) => EntryDetailsSheet(
        fields: fields,
        owner: context,
        initialNote: initialNote,
      ),
    );
  }

  @override
  State<EntryDetailsSheet> createState() => _EntryDetailsSheetState();
}

class _EntryDetailsSheetState extends State<EntryDetailsSheet> {
  late final TextEditingController _note;

  @override
  void initState() {
    super.initState();
    _note = TextEditingController(text: widget.initialNote)
      ..addListener(_applyNote);
  }

  void _applyNote() {
    final owner = widget.owner;
    if (owner.mounted && widget.fields.noteController.text != _note.text) {
      widget.fields.noteController.text = _note.text;
    }
  }

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      // Keeps the note above the keyboard.
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: CcPickerSheetFrame(
        title: el.tr(PrjLocaleKeys.transaction_more_details),
        icon: Icons.notes_rounded,
        hasScrollableBody: true,
        hasCancel: false,
        onConfirm: () => Navigator.of(context).pop(),
        body: SingleChildScrollView(
          padding: EdgeInsets.all(context.respPadding(CcPaddingParams.PAGE_MD)),
          child: EntryDetailsFields(
            date: widget.fields.date,
            onDateSelected: (date) {
              if (widget.owner.mounted) widget.fields.onDateSelected(date);
            },
            onCalendarTap: () async {
              if (widget.owner.mounted)
                await widget.fields.onCalendarTap?.call();
            },
            noteController: _note,
            onNoteTap: () {
              if (widget.owner.mounted) widget.fields.onNoteTap?.call();
            },
            activeColor: widget.fields.activeColor,
            hideDate: widget.fields.hideDate,
            extra: widget.fields.extra,
            hasExtraFirst: widget.fields.hasExtraFirst,
          ),
        ),
      ),
    );
  }
}
