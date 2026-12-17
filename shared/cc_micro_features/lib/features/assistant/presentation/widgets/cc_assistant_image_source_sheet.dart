import 'package:cc_sdk_ui/export_cc_sdk_ui.dart';
import 'package:easy_localization/easy_localization.dart' as el;
import 'package:flutter/material.dart';

import '../../../../l10n/cc_mf_locale_keys.dart';

/// Generic fallback for hosts that do not supply an image source picker.
class CcAssistantImageSourceSheet extends StatelessWidget {
  const CcAssistantImageSourceSheet({super.key});

  static Future<bool?> show(BuildContext context) =>
      CcAdaptiveBottomSheet.show<bool>(
        context: context,
        builder: (_) => const CcAssistantImageSourceSheet(),
      );

  @override
  Widget build(BuildContext context) => CcPickerSheetFrame(
    title: el.tr(CcMfLocaleKeys.assistant_photo_source),
    icon: Icons.camera_alt_outlined,
    body: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        ListTile(
          leading: const CcPackIcon(Icons.camera_alt_outlined),
          title: Text(el.tr(CcMfLocaleKeys.assistant_camera)),
          onTap: () => Navigator.of(context).pop(true),
        ),
        ListTile(
          leading: const CcPackIcon(Icons.photo_library_outlined),
          title: Text(el.tr(CcMfLocaleKeys.assistant_gallery)),
          onTap: () => Navigator.of(context).pop(false),
        ),
      ],
    ),
  );
}
