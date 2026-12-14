import 'package:cc_sdk_ui/export_cc_sdk_ui.dart';
import 'package:easy_localization/easy_localization.dart' as el;
import 'package:flutter/material.dart';
import 'package:lottie/lottie.dart';

import '../../../../l10n/cc_mf_locale_keys.dart';

class CcAssistantGuideSheet extends StatefulWidget {
  const CcAssistantGuideSheet({super.key, required this.pages});

  final List<({String title, String example, IconData icon})> pages;
  static const package = 'cc_micro_features';
  static const asset = 'assets/lottie/assistant_input_guide.json';

  static Future<void> show(
    BuildContext context,
    List<({String title, String example, IconData icon})> pages,
  ) => showModalBottomSheet<void>(
    context: context,
    backgroundColor: context.ccColorScheme.surface,
    useSafeArea: true,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (_) => CcAssistantGuideSheet(pages: pages),
  );

  @override
  State<CcAssistantGuideSheet> createState() => _CcAssistantGuideSheetState();
}

class _CcAssistantGuideSheetState extends State<CcAssistantGuideSheet> {
  late final _pager = PageController(initialPage: widget.pages.length * 1000);
  int _index = 0;

  @override
  void dispose() {
    _pager.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = context.ccColorScheme;
    return SafeArea(
      top: false,
      child: FractionallySizedBox(
        heightFactor: 0.64,
        child: Column(
          children: [
            Text(
              el.tr(CcMfLocaleKeys.assistant_guide),
              style: context.ccTextTheme.titleMedium,
            ),
            const CcSpaceSM(),
            Expanded(
              child: PageView.builder(
                controller: _pager,
                onPageChanged: (page) =>
                    setState(() => _index = page % widget.pages.length),
                itemBuilder: (context, index) {
                  final (:title, :example, :icon) =
                      widget.pages[index % widget.pages.length];
                  return SingleChildScrollView(
                    padding: EdgeInsets.all(context.respDim(16)),
                    child: Column(
                      children: [
                        Stack(
                          alignment: Alignment.center,
                          children: [
                            SizedBox(
                              height: context.respDim(88),
                              child: Lottie.asset(
                                CcAssistantGuideSheet.asset,
                                package: CcAssistantGuideSheet.package,
                                animate: !MediaQuery.disableAnimationsOf(
                                  context,
                                ),
                              ),
                            ),
                            CcPackIcon(
                              icon,
                              size: context.respIconSize(baseSize: 26),
                              color: scheme.primary,
                            ),
                          ],
                        ),
                        const CcSpaceMD(),
                        CcFormLabel(
                          text: title,
                          align: Alignment.center,
                          textAlign: TextAlign.center,
                        ),
                        const CcSpaceSM(),
                        Text(
                          example,
                          textAlign: TextAlign.center,
                          style: context.ccTextTheme.bodyMedium,
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                for (var index = 0; index < widget.pages.length; index++)
                  Container(
                    width: context.respDim(8),
                    height: context.respDim(8),
                    margin: EdgeInsets.symmetric(
                      horizontal: context.respDim(4),
                    ),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: _index == index
                          ? scheme.primary
                          : scheme.outlineVariant,
                    ),
                  ),
              ],
            ),
            const CcSpaceLG(),
          ],
        ),
      ),
    );
  }
}
