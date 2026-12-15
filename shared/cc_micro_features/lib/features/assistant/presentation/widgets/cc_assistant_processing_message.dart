import 'package:cc_sdk_ui/export_cc_sdk_ui.dart';
import 'package:flutter/material.dart';
import 'package:lottie/lottie.dart';

import 'cc_assistant_guide_sheet.dart';

class CcAssistantProcessingMessage extends StatelessWidget {
  const CcAssistantProcessingMessage({super.key, required this.stage});

  final String stage;

  @override
  Widget build(BuildContext context) => Semantics(
    liveRegion: true,
    child: Row(
      children: [
        SizedBox(
          width: context.respDim(40),
          height: context.respDim(32),
          child: Lottie.asset(
            CcAssistantGuideSheet.asset,
            package: CcAssistantGuideSheet.package,
            animate: !MediaQuery.disableAnimationsOf(context),
          ),
        ),
        const CcSpaceSM(),
        Flexible(child: CcFormLabel(text: stage)),
      ],
    ),
  );
}
