import 'package:cc_sdk_ui/export_cc_sdk_ui.dart';
import 'package:easy_localization/easy_localization.dart' as el;
import 'package:flutter/material.dart';
import 'package:message/export_message.dart';
import 'package:theme/export_theme.dart';

/// Bottom sheet for the app's look: the theme mode (light or dark) and the
/// style (Standard or Pop), then Cancel / OK. Returns both choices, or null
/// when cancelled; the caller applies them.
///
/// ```dart
/// final picked = await AppearancePickerSheet.show(
///   context,
///   mode: ThemeMode.light,
///   style: AppStyle.standard,
/// );
/// ```
class AppearancePickerSheet extends StatefulWidget {
  const AppearancePickerSheet({
    super.key,
    required this.mode,
    required this.style,
  });

  final ThemeMode mode;
  final AppStyle style;

  static Future<({ThemeMode mode, AppStyle style})?> show(
    BuildContext context, {
    required ThemeMode mode,
    required AppStyle style,
  }) => CcAdaptiveBottomSheet.show<({ThemeMode mode, AppStyle style})>(
    context: context,
    builder: (_) => AppearancePickerSheet(mode: mode, style: style),
  );

  /// The modes the user can pick.
  static const List<ThemeMode> modes = [ThemeMode.light, ThemeMode.dark];

  /// The translated name of [mode].
  static String modeLabelOf(ThemeMode mode) => el.tr(
    mode == ThemeMode.dark
        ? PrjLocaleKeys.settings_theme_dark
        : PrjLocaleKeys.settings_theme_light,
  );

  /// The translated name of [style].
  static String styleLabelOf(AppStyle style) => el.tr(switch (style) {
    AppStyle.standard => PrjLocaleKeys.settings_app_style_standard,
    AppStyle.pop => PrjLocaleKeys.settings_app_style_pop,
  });

  /// Both choices on one line, for the Profile row.
  static String summaryOf(ThemeMode mode, AppStyle style) =>
      '${modeLabelOf(mode)} · ${styleLabelOf(style)}';

  @override
  State<AppearancePickerSheet> createState() => _AppearancePickerSheetState();
}

class _AppearancePickerSheetState extends State<AppearancePickerSheet> {
  late ThemeMode _mode = widget.mode;
  late AppStyle _style = widget.style;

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
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _buildSectionTitle(el.tr(PrjLocaleKeys.settings_theme_mode)),
            for (final mode in AppearancePickerSheet.modes)
              _buildTile(
                icon: mode == ThemeMode.dark
                    ? Icons.dark_mode_rounded
                    : Icons.light_mode_rounded,
                title: AppearancePickerSheet.modeLabelOf(mode),
                hasSelected: mode == _mode,
                onTap: () => setState(() => _mode = mode),
              ),
            const CcSpaceSM(),
            _buildSectionTitle(el.tr(PrjLocaleKeys.settings_app_style)),
            for (final style in AppStyle.values)
              _buildTile(
                icon: style == AppStyle.pop
                    ? Icons.auto_awesome_rounded
                    : Icons.crop_square_rounded,
                title: AppearancePickerSheet.styleLabelOf(style),
                hasSelected: style == _style,
                onTap: () => setState(() => _style = style),
              ),
          ],
        ),
      ),
      onConfirm: () => Navigator.of(context).pop((mode: _mode, style: _style)),
    );
  }

  Widget _buildSectionTitle(String title) {
    return Padding(
      padding: EdgeInsets.only(
        bottom: context.respPadding(CcPaddingParams.SPACE_SM),
      ),
      child: Text(
        title,
        style: context.ccTextTheme.labelLarge?.copyWith(
          color: context.ccColorScheme.onSurfaceVariant,
          fontWeight: CcTypographyParams.bold,
        ),
      ),
    );
  }

  Widget _buildTile({
    required IconData icon,
    required String title,
    required bool hasSelected,
    required VoidCallback onTap,
  }) {
    return Padding(
      padding: EdgeInsets.only(
        bottom: context.respPadding(CcPaddingParams.SPACE_SM),
      ),
      child: CcOptionTile(
        leading: CcPackIcon(icon, color: context.ccColorScheme.primary),
        title: title,
        hasSelected: hasSelected,
        onTap: onTap,
      ),
    );
  }
}
