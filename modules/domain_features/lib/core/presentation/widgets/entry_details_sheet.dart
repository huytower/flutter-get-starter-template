import 'package:cc_sdk_ui/export_cc_sdk_ui.dart';
import 'package:easy_localization/easy_localization.dart' as el;
import 'package:flutter/material.dart';
import 'package:message/export_message.dart';

import 'entry_details_fields.dart';

/// [EntryDetailsFields] in a bottom sheet, so the entry form stays short.
/// Changes apply as they are made; OK only closes the sheet.
class EntryDetailsSheet extends StatelessWidget {
  const EntryDetailsSheet({super.key, required this.fields});

  final EntryDetailsFields fields;

  static Future<void> show(BuildContext context, EntryDetailsFields fields) =>
      CcAdaptiveBottomSheet.show<void>(
        context: context,
        builder: (_) => EntryDetailsSheet(fields: fields),
      );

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
          child: fields,
        ),
      ),
    );
  }
}
