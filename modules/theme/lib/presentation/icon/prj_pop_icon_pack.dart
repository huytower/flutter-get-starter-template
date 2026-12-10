import 'package:cc_sdk_ui/export_cc_sdk_ui.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import 'prj_accent_color_mapper.dart';
import 'prj_pop_controls.dart';
import 'prj_pop_icons.dart';

/// The Pop style's colour icon for each Material glyph the app illustrates
/// with. Registered in the Pop theme only, so every `CcPackIcon` (and the SDK
/// widgets built on it) changes with the style and Standard stays as it is.
///
/// Controls (back, close, chevrons, ...) and the few glyphs without colour art
/// get a 3D ball from [PrjPopControls]. A glyph listed nowhere keeps its
/// Material look (brand marks); add the pair here when a new screen needs one.
abstract final class PrjPopIconPack {
  static const CcIconPack pack = CcIconPack(build);

  /// Arrows take the colour the glyph would have had, because it carries a
  /// meaning (money in, money out).
  static final Map<IconData, String> arrows = {
    for (final icon in [
      Icons.north_east,
      Icons.north_east_rounded,
      Icons.arrow_circle_up,
      Icons.arrow_circle_up_rounded,
      Icons.arrow_circle_up_outlined,
    ])
      icon: PrjPopIcons.arrowUp,
    for (final icon in [
      Icons.south_west,
      Icons.south_west_rounded,
      Icons.arrow_circle_down,
      Icons.arrow_circle_down_rounded,
      Icons.arrow_circle_down_outlined,
    ])
      icon: PrjPopIcons.arrowDown,
  };

  /// Pop icon name → the glyphs it replaces.
  static final Map<String, List<IconData>> _artwork = {
    'bank': [Icons.account_balance, Icons.account_balance_outlined],
    'bell': [Icons.notifications_rounded, Icons.notifications_active_outlined],
    'blocks': [
      Icons.category_rounded,
      Icons.apps_rounded,
      Icons.category,
      Icons.crop_square_rounded,
    ],
    'bolt': [Icons.bolt, Icons.bolt_rounded],
    'book': [Icons.menu_book_rounded],
    'cake': [Icons.cake_outlined, Icons.cake_rounded],
    'calculator': [Icons.calculate_outlined, Icons.exposure_plus_1_rounded],
    'calendar': [
      Icons.calendar_month,
      Icons.calendar_month_rounded,
      Icons.event_rounded,
      Icons.calendar_today,
      Icons.calendar_today_outlined,
      Icons.calendar_today_rounded,
      Icons.edit_calendar_rounded,
      Icons.event,
      Icons.event_outlined,
      Icons.event_available_rounded,
      Icons.event_repeat,
      Icons.event_repeat_rounded,
    ],
    'camera': [Icons.camera_alt_outlined, Icons.camera_alt_rounded],
    'chart': [
      Icons.bar_chart,
      Icons.auto_graph_rounded,
      Icons.bar_chart_rounded,
    ],
    'chat': [Icons.sms_rounded],
    'clipboard': [
      Icons.fact_check_rounded,
      Icons.fact_check,
      Icons.fact_check_outlined,
    ],
    'clock': [Icons.access_alarm, Icons.access_time_rounded],
    'cloud': [
      Icons.cloud_sync_rounded,
      Icons.cloud_done_rounded,
      Icons.cloud_outlined,
    ],
    'coins': [Icons.attach_money_rounded, Icons.paid_outlined],
    'document': [Icons.description_rounded],
    'error': [
      Icons.error,
      Icons.error_rounded,
      Icons.error_outline,
      Icons.error_outline_rounded,
    ],
    'fingerprint': [Icons.fingerprint],
    'globe': [Icons.language, Icons.language_rounded, Icons.public_rounded],
    'handshake': [
      Icons.handshake,
      Icons.handshake_outlined,
      Icons.handshake_rounded,
    ],
    'happy': [Icons.sentiment_very_satisfied_rounded],
    'house': [Icons.home_outlined, Icons.home_rounded],
    'inbox': [Icons.inbox_outlined],
    'info': [
      Icons.announcement_outlined,
      Icons.info_outline,
      Icons.info_outline_rounded,
      Icons.info_sharp,
    ],
    'leaf': [Icons.eco, Icons.eco_outlined, Icons.eco_rounded],
    'link': [Icons.link_rounded],
    'lock': [
      Icons.lock_outline,
      Icons.lock_outline_rounded,
      Icons.lock_rounded,
      Icons.lock_clock,
      Icons.lock_clock_outlined,
      Icons.lock_clock_rounded,
    ],
    'medal': [
      Icons.workspace_premium_outlined,
      Icons.workspace_premium_rounded,
    ],
    'mic': [Icons.mic_none_rounded, Icons.mic_rounded],
    'moon': [Icons.dark_mode_rounded],
    'note': [
      Icons.edit,
      Icons.edit_note_rounded,
      Icons.edit_outlined,
      Icons.edit_rounded,
      Icons.notes_rounded,
    ],
    'palette': [Icons.palette_rounded],
    'phone': [Icons.system_update_rounded],
    'photo': [Icons.photo_library_outlined],
    'pie': [Icons.pie_chart_outline_rounded, Icons.pie_chart_rounded],
    'play': [Icons.play_circle_outline_rounded],
    'receipt': [Icons.document_scanner_rounded, Icons.receipt_long_outlined],
    'scales': [Icons.balance_rounded],
    'shield': [
      Icons.privacy_tip_rounded,
      Icons.security_rounded,
      Icons.shield_outlined,
      Icons.shield_rounded,
    ],
    'sliders': [Icons.settings, Icons.tune_rounded],
    'sparkles': [
      Icons.auto_awesome,
      Icons.auto_awesome_outlined,
      Icons.auto_awesome_rounded,
    ],
    'star': [Icons.star_rounded, Icons.star_rate_rounded, Icons.stars_outlined],
    'store': [Icons.storefront_rounded],
    'success': [
      Icons.check_circle,
      Icons.check_circle_rounded,
      Icons.check_circle_outline,
      Icons.check_circle_outline_rounded,
    ],
    'sun': [Icons.light_mode_rounded],
    'tag': [Icons.local_offer_outlined],
    'thumb_down': [Icons.thumb_down_alt_rounded],
    'thumb_up': [Icons.thumb_up_alt_outlined, Icons.thumb_up_alt_rounded],
    'transfer': [
      Icons.currency_exchange_rounded,
      Icons.swap_vert_rounded,
      Icons.sync_alt_rounded,
    ],
    'trash': [Icons.delete_outline, Icons.delete_outline_rounded],
    'trend_down': [Icons.trending_down_rounded],
    'trend_up': [
      Icons.trending_up,
      Icons.trending_up_outlined,
      Icons.trending_up_rounded,
    ],
    'undo': [Icons.undo_rounded],
    'unlock': [Icons.lock_open_rounded],
    'user': [
      Icons.login_rounded,
      Icons.person_outline_rounded,
      Icons.person_remove_rounded,
      Icons.person_rounded,
    ],
    'wallet': [
      Icons.account_balance_wallet,
      Icons.account_balance_wallet_outlined,
      Icons.account_balance_wallet_rounded,
    ],
    'warning': [
      Icons.warning_amber_outlined,
      Icons.warning_amber_rounded,
      Icons.warning_outlined,
    ],
    'wave': [Icons.waving_hand],
  };

  static final Map<IconData, String> glyphs = {
    for (final entry in _artwork.entries)
      for (final icon in entry.value) icon: entry.key,
  };

  /// Ink for a control drawn with no colour at all.
  static const Color _defaultInk = Color(0xFF34425A);

  static final Map<(IconData, Color), String> _controlSvgs = {};

  /// See [CcIconArtBuilder]. A see-through [color] fades the artwork alike.
  static Widget? build(IconData icon, double size, Color? color) {
    final arrow = arrows[icon];
    final name = arrow ?? glyphs[icon];
    final control = name == null ? PrjPopControls.shapes[icon] : null;
    if (name == null && control == null) return null;
    final ink = (color ?? _defaultInk).withValues(alpha: 1);
    // A white arrow sits on a coloured fill: keep the art's own blue there.
    final hasWhite = ink.r == 1 && ink.g == 1 && ink.b == 1;
    final art = control != null
        ? SvgPicture.string(
            _controlSvgs.putIfAbsent((icon, ink), () => control.svg(ink)),
            width: size,
            height: size,
          )
        : SvgPicture.asset(
            PrjPopIcons.assetOf(name!),
            package: 'theme',
            width: size,
            height: size,
            colorMapper: arrow == null || color == null || hasWhite
                ? null
                : PrjAccentColorMapper(ink),
          );
    final opacity = color?.a ?? 1;
    return opacity >= 1 ? art : Opacity(opacity: opacity, child: art);
  }
}
