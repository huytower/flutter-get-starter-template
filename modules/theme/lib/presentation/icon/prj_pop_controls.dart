import 'package:flutter/material.dart';

import 'prj_pop_control_shape.dart';

/// The Pop style's 3D balls for control glyphs (back, close, chevrons, ...)
/// and for the few glyphs that have no colour art, in the glyph's colour.
abstract final class PrjPopControls {
  static const _back = PrjPopControlShape.stroke(['M15 4.5 7.5 12l7.5 7.5']);
  static const _forward = PrjPopControlShape.stroke(['M9 4.5 16.5 12 9 19.5']);
  static const _down = PrjPopControlShape.stroke(['M5.5 9 12 15.5 18.5 9']);
  static const _up = PrjPopControlShape.stroke(['M5.5 15 12 8.5l6.5 6.5']);
  static const _close = PrjPopControlShape.stroke(['M6 6l12 12M18 6 6 18']);
  static const _add = PrjPopControlShape.stroke(['M12 4.5v15M4.5 12h15']);
  static const _remove = PrjPopControlShape.stroke(['M4.5 12h15']);
  static const _check = PrjPopControlShape.stroke(['M4.5 12.5l5 5L19.5 7']);
  static const _filter = PrjPopControlShape.fill([
    'M3.5 4.5h17a1 1 0 0 1 .8 1.6l-6.3 7.4v5.3a1 1 0 0 1-.5.9l-3 1.8a1 1 0 0 1-1.5-.9v-7.1L2.7 6.1a1 1 0 0 1 .8-1.6Z',
  ]);

  static final Map<IconData, PrjPopControlShape> shapes = {
    for (final icon in [
      Icons.arrow_back_ios_new_rounded,
      Icons.arrow_back_ios_rounded,
      Icons.chevron_left_rounded,
    ])
      icon: _back,
    Icons.arrow_back: const PrjPopControlShape.stroke([
      'M19.5 12H5M11 5.5 4.5 12l6.5 6.5',
    ]),
    for (final icon in [Icons.chevron_right, Icons.chevron_right_rounded])
      icon: _forward,
    for (final icon in [
      Icons.keyboard_arrow_down_rounded,
      Icons.expand_more_rounded,
    ])
      icon: _down,
    Icons.keyboard_arrow_up_rounded: _up,
    Icons.keyboard_double_arrow_left_rounded: const PrjPopControlShape.stroke([
      'M12 5.5 5.5 12l6.5 6.5M18.5 5.5 12 12l6.5 6.5',
    ]),
    Icons.keyboard_double_arrow_right_rounded: const PrjPopControlShape.stroke([
      'M12 5.5l6.5 6.5-6.5 6.5M5.5 5.5 12 12l-6.5 6.5',
    ]),
    for (final icon in [
      Icons.close,
      Icons.close_rounded,
      Icons.close_outlined,
      Icons.clear_rounded,
    ])
      icon: _close,
    for (final icon in [Icons.add, Icons.add_rounded]) icon: _add,
    Icons.remove: _remove,
    for (final icon in [Icons.check, Icons.check_rounded]) icon: _check,
    Icons.add_circle_outline_rounded: const PrjPopControlShape.ball([
      'M12 7.5v9M7.5 12h9',
    ]),
    for (final icon in [
      Icons.remove_circle_outline,
      Icons.remove_circle_outline_rounded,
    ])
      icon: const PrjPopControlShape.ball(['M7.5 12h9']),
    Icons.help_outline: const PrjPopControlShape.ball([
      'M9.6 9.4a2.5 2.5 0 1 1 3.4 2.3c-.6.3-1 .8-1 1.5v.4M12 16.8v.1',
    ]),
    Icons.radio_button_unchecked_rounded: const PrjPopControlShape.socket(),
    Icons.check_box_outline_blank_rounded: const PrjPopControlShape.socket(
      hasSquare: true,
    ),
    Icons.check_box_rounded: const PrjPopControlShape.stroke([
      'M4.5 12.5l5 5L19.5 7',
    ], hasSquare: true),
    Icons.copy_rounded: const PrjPopControlShape.fill([
      'M11 8h7.5A2.5 2.5 0 0 1 21 10.5V18a2.5 2.5 0 0 1-2.5 2.5H11A2.5 2.5 0 0 1 8.5 18v-7.5A2.5 2.5 0 0 1 11 8Z',
      'M5.5 3.5H13a2 2 0 0 1 2 2V6.5h-4A4.5 4.5 0 0 0 6.5 11v4h-1a2 2 0 0 1-2-2V5.5a2 2 0 0 1 2-2Z',
    ]),
    for (final icon in [Icons.filter_alt_rounded, Icons.filter_alt_outlined])
      icon: _filter,
    Icons.visibility_rounded: const PrjPopControlShape.fill([
      'M12 5c6.2 0 9.8 6.1 9.9 6.4a1.2 1.2 0 0 1 0 1.2C21.8 12.9 18.2 19 12 19S2.2 12.9 2.1 12.6a1.2 1.2 0 0 1 0-1.2C2.2 11.1 5.8 5 12 5Zm0 3.5a3.5 3.5 0 1 0 0 7 3.5 3.5 0 0 0 0-7Z',
    ]),
    Icons.visibility_off_rounded: const PrjPopControlShape.stroke([
      'M9.9 5.8A9.7 9.7 0 0 1 12 5.5c6 0 9.5 6.5 9.5 6.5a16 16 0 0 1-2.6 3.4M6.5 7.2C3.9 8.9 2.5 12 2.5 12S6 18.5 12 18.5a9 9 0 0 0 4.4-1.1M3.5 3.5l17 17M9.9 9.9a3 3 0 0 0 4.2 4.2',
    ], width: 2.5),
    Icons.more_horiz: const PrjPopControlShape.fill([
      'M5.5 9.6a2.4 2.4 0 1 1 0 4.8 2.4 2.4 0 0 1 0-4.8Z',
      'M12 9.6a2.4 2.4 0 1 1 0 4.8 2.4 2.4 0 0 1 0-4.8Z',
      'M18.5 9.6a2.4 2.4 0 1 1 0 4.8 2.4 2.4 0 0 1 0-4.8Z',
    ]),
    for (final icon in [Icons.drag_indicator, Icons.drag_indicator_rounded])
      icon: const PrjPopControlShape.fill([
        'M9 4.5a1.8 1.8 0 1 1 0 3.6 1.8 1.8 0 0 1 0-3.6Z',
        'M15 4.5a1.8 1.8 0 1 1 0 3.6 1.8 1.8 0 0 1 0-3.6Z',
        'M9 10.2a1.8 1.8 0 1 1 0 3.6 1.8 1.8 0 0 1 0-3.6Z',
        'M15 10.2a1.8 1.8 0 1 1 0 3.6 1.8 1.8 0 0 1 0-3.6Z',
        'M9 15.9a1.8 1.8 0 1 1 0 3.6 1.8 1.8 0 0 1 0-3.6Z',
        'M15 15.9a1.8 1.8 0 1 1 0 3.6 1.8 1.8 0 0 1 0-3.6Z',
      ]),
    Icons.arrow_drop_down_rounded: const PrjPopControlShape.fill([
      'M7.8 9.5h8.4a1 1 0 0 1 .7 1.7l-4.2 4.2a1 1 0 0 1-1.4 0l-4.2-4.2a1 1 0 0 1 .7-1.7Z',
    ]),
    Icons.arrow_drop_up_rounded: const PrjPopControlShape.fill([
      'M7.8 14.5h8.4a1 1 0 0 0 .7-1.7l-4.2-4.2a1 1 0 0 0-1.4 0l-4.2 4.2a1 1 0 0 0 .7 1.7Z',
    ]),
    Icons.stop_rounded: const PrjPopControlShape.fill([
      'M7 6h10a1 1 0 0 1 1 1v10a1 1 0 0 1-1 1H7a1 1 0 0 1-1-1V7a1 1 0 0 1 1-1Z',
    ]),
    Icons.send_outlined: const PrjPopControlShape.stroke([
      'M3 4L21 12L3 20L6 12ZM6 12H21',
    ], width: 1.7),
    Icons.send_rounded: const PrjPopControlShape.fill([
      'M3.6 4.3a1 1 0 0 1 1.3-1.2l16 8a1 1 0 0 1 0 1.8l-16 8a1 1 0 0 1-1.3-1.2L5.6 13H12a1 1 0 0 0 0-2H5.6Z',
    ]),
    Icons.backspace_outlined: const PrjPopControlShape.stroke([
      'M8.5 5h11A1.5 1.5 0 0 1 21 6.5v11a1.5 1.5 0 0 1-1.5 1.5h-11L3 12ZM11.5 9.5l5 5M16.5 9.5l-5 5',
    ], width: 2.4),
    Icons.replay: const PrjPopControlShape.stroke([
      'M5 12a7 7 0 1 0 2.1-5M5 4.5V9h4.5',
    ]),
    Icons.star_border_rounded: const PrjPopControlShape.stroke([
      'M12 3.8l2.5 5 5.5.8-4 3.9.9 5.5L12 16.4 7.1 19l.9-5.5-4-3.9 5.5-.8Z',
    ], width: 2.3),
    Icons.tag: const PrjPopControlShape.stroke([
      'M9.5 4 7.5 20M16.5 4l-2 16M4.5 9h16M3.5 15h16',
    ], width: 2.5),
    Icons.numbers: const PrjPopControlShape.stroke([
      'M9.5 4 7.5 20M16.5 4l-2 16M4.5 9h16M3.5 15h16',
    ], width: 2.5),
    Icons.alternate_email: const PrjPopControlShape.stroke([
      'M16 12a4 4 0 1 1-1.2-2.9M16 8v5a2.5 2.5 0 0 0 5 0v-1a9 9 0 1 0-3.6 7.2',
    ], width: 2.6),
    Icons.cloud_off_rounded: const PrjPopControlShape.stroke([
      'M8.5 6.6A6 6 0 0 1 17.6 10a4 4 0 0 1 2.2 7M15 18H7a4.2 4.2 0 0 1-.9-8.3M3.5 3.5l17 17',
    ], width: 2.6),
    Icons.place: const PrjPopControlShape.fill([
      'M12 2.5a7 7 0 0 0-7 7c0 5 7 12 7 12s7-7 7-12a7 7 0 0 0-7-7Zm0 4.5a2.5 2.5 0 1 1 0 5 2.5 2.5 0 0 1 0-5Z',
    ]),
  };
}
