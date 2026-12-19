import 'package:cc_sdk_ui/export_cc_sdk_ui.dart';
import 'package:easy_localization/easy_localization.dart' as el;
import 'package:flutter/material.dart';
import 'package:message/export_message.dart';

class AssistantDuplicateActions extends StatelessWidget {
  const AssistantDuplicateActions({
    super.key,
    required this.onRecord,
    required this.onCancel,
  });
  final VoidCallback? onRecord;
  final VoidCallback? onCancel;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    mainAxisSize: MainAxisSize.min,
    children: [
      Text(
        el.tr(PrjLocaleKeys.assistant_duplicate_question),
        style: context.ccTextTheme.bodyMedium,
      ),
      const CcSpaceSM(),
      Wrap(
        spacing: context.respPadding(CcPaddingParams.SPACE_SM),
        runSpacing: context.respPadding(CcPaddingParams.SPACE_XS),
        children: [
          FilledButton(
            onPressed: onRecord,
            child: Text(el.tr(PrjLocaleKeys.assistant_record_anyway)),
          ),
          OutlinedButton(
            onPressed: onCancel,
            child: Text(el.tr(PrjLocaleKeys.assistant_cancel_duplicate)),
          ),
        ],
      ),
    ],
  );
}
