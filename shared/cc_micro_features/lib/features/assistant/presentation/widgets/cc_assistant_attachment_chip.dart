import 'package:cc_sdk_ui/export_cc_sdk_ui.dart';
import 'package:easy_localization/easy_localization.dart' as el;
import 'package:flutter/material.dart';

import '../../../../l10n/cc_mf_locale_keys.dart';

class CcAssistantAttachmentChip extends StatelessWidget {
  const CcAssistantAttachmentChip({super.key, this.onDeleted});

  final VoidCallback? onDeleted;

  @override
  Widget build(BuildContext context) => InputChip(
    label: Text(el.tr(CcMfLocaleKeys.assistant_photo_added)),
    labelStyle: context.ccTextTheme.labelMedium,
    deleteIcon: const CcPackIcon(Icons.close_rounded),
    onDeleted: onDeleted,
  );
}
