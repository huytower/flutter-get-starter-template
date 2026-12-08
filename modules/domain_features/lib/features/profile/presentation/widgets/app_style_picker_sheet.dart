import 'package:cc_sdk_ui/export_cc_sdk_ui.dart';
import 'package:easy_localization/easy_localization.dart' as el;
import 'package:flutter/material.dart';
import 'package:message/export_message.dart';
import 'package:theme/export_theme.dart';

/// Bottom sheet for choosing the app style (Standard or Pop), then Cancel /
/// OK. Returns the picked [AppStyle], or null when cancelled; the caller
/// applies it.
class AppStylePickerSheet extends StatefulWidget {
  const AppStylePickerSheet({super.key, required this.current});

  final AppStyle current;

  static Future<AppStyle?> show(BuildContext context, AppStyle current) =>
      CcAdaptiveBottomSheet.show<AppStyle>(
        context: context,
        builder: (_) => AppStylePickerSheet(current: current),
      );

  /// The translated name of [style].
  static String labelOf(AppStyle style) => el.tr(switch (style) {
    AppStyle.standard => PrjLocaleKeys.settings_app_style_standard,
    AppStyle.pop => PrjLocaleKeys.settings_app_style_pop,
  });

  /// The icon of [style].
  static IconData iconOf(AppStyle style) => switch (style) {
    AppStyle.standard => Icons.crop_square_rounded,
    AppStyle.pop => Icons.auto_awesome_rounded,
  };

  @override
  State<AppStylePickerSheet> createState() => _AppStylePickerSheetState();
}

class _AppStylePickerSheetState extends State<AppStylePickerSheet> {
  late AppStyle _selected = widget.current;

  @override
  Widget build(BuildContext context) {
    return CcPickerSheetFrame(
      title: el.tr(PrjLocaleKeys.settings_app_style),
      icon: Icons.style_rounded,
      confirmLabel: el.tr(PrjLocaleKeys.common_select),
      body: CcSymmetricPadding(
        horizontal: CcPaddingParams.PAGE_MD,
        vertical: CcPaddingParams.SPACE_SM,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [for (final style in AppStyle.values) _buildTile(style)],
        ),
      ),
      onConfirm: () => Navigator.of(context).pop(_selected),
    );
  }

  Widget _buildTile(AppStyle style) {
    return Padding(
      padding: EdgeInsets.only(
        bottom: context.respPadding(CcPaddingParams.SPACE_SM),
      ),
      child: CcOptionTile(
        leading: Icon(
          AppStylePickerSheet.iconOf(style),
          color: context.ccColorScheme.primary,
        ),
        title: AppStylePickerSheet.labelOf(style),
        hasSelected: style == _selected,
        onTap: () => setState(() => _selected = style),
      ),
    );
  }
}
