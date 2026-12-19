import 'package:cc_sdk_ui/export_cc_sdk_ui.dart';
import 'package:flutter/material.dart';

import 'cc_assistant_artwork.dart';

class CcAssistantWelcome extends StatelessWidget {
  const CcAssistantWelcome({
    super.key,
    required this.image,
    required this.extent,
    required this.intro,
    required this.controller,
  });

  final ImageProvider<Object> image;
  final double extent;
  final String intro;
  final ScrollController controller;

  @override
  Widget build(BuildContext context) => CustomScrollView(
    controller: controller,
    keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
    slivers: [
      SliverFillRemaining(
        hasScrollBody: false,
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              CcAssistantArtwork(image: image, extent: extent),
              const CcSpaceMD(),
              Text(
                intro,
                textAlign: TextAlign.center,
                style: context.ccTextTheme.bodyMedium?.copyWith(
                  color: context.ccColorScheme.onSurface,
                ),
              ),
            ],
          ),
        ),
      ),
    ],
  );
}
