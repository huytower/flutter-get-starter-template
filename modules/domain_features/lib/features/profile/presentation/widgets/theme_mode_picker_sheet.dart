import 'package:cc_sdk_ui/export_cc_sdk_ui.dart';
import 'package:easy_localization/easy_localization.dart' as el;
import 'package:flutter/material.dart';
import 'package:message/export_message.dart';

/// Bottom sheet for choosing the theme mode: follow the system, light or
/// dark, then Cancel / OK. Returns the picked [ThemeMode], or null when
/// cancelled; the caller applies it.
///
/// ```dart
/// final picked = await ThemeModePickerSheet.show(context, ThemeMode.system);
/// ```
class ThemeModePickerSheet extends StatefulWidget {
  const ThemeModePickerSheet({super.key, required this.current});

  final ThemeMode current;

  static Future<ThemeMode?> show(BuildContext context, ThemeMode current) =>
      CcAdaptiveBottomSheet.show<ThemeMode>(
        context: context,
        builder: (_) => ThemeModePickerSheet(current: current),
      );

  /// The translated name of [mode].
  static String labelOf(ThemeMode mode) => el.tr(switch (mode) {
    ThemeMode.system => PrjLocaleKeys.settings_theme_system,
    ThemeMode.light => PrjLocaleKeys.settings_theme_light,
    ThemeMode.dark => PrjLocaleKeys.settings_theme_dark,
  });

  /// The icon of [mode].
  static IconData iconOf(ThemeMode mode) => switch (mode) {
    ThemeMode.system => Icons.brightness_auto_rounded,
    ThemeMode.light => Icons.light_mode_rounded,
    ThemeMode.dark => Icons.dark_mode_rounded,
  };

  @override
  State<ThemeModePickerSheet> createState() => _ThemeModePickerSheetState();
}

class _ThemeModePickerSheetState extends State<ThemeModePickerSheet> {
  late ThemeMode _selected = widget.current;

  @override
  Widget build(BuildContext context) {
    return CcPickerSheetFrame(
      title: el.tr(PrjLocaleKeys.settings_theme),
      icon: Icons.palette_rounded,
      confirmLabel: el.tr(PrjLocaleKeys.common_select),
      body: CcSymmetricPadding(
        horizontal: CcPaddingParams.PAGE_MD,
        vertical: CcPaddingParams.SPACE_SM,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [for (final mode in ThemeMode.values) _buildTile(mode)],
        ),
      ),
      onConfirm: () => Navigator.of(context).pop(_selected),
    );
  }

  Widget _buildTile(ThemeMode mode) {
    return Padding(
      padding: EdgeInsets.only(
        bottom: context.respPadding(CcPaddingParams.SPACE_SM),
      ),
      child: CcOptionTile(
        leading: Icon(
          ThemeModePickerSheet.iconOf(mode),
          color: context.ccColorScheme.primary,
        ),
        title: ThemeModePickerSheet.labelOf(mode),
        hasSelected: mode == _selected,
        onTap: () => setState(() => _selected = mode),
      ),
    );
  }
}
