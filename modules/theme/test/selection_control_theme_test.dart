import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:theme/export_theme.dart';

void main() {
  for (final style in AppStyle.values) {
    for (final brightness in Brightness.values) {
      test('resting controls use neutral colors: $style $brightness', () {
        final theme = brightness == Brightness.light
            ? createLightTheme(style)
            : createDarkTheme(style);
        final neutral = theme.colorScheme.onSurfaceVariant;
        final border = (theme.checkboxTheme.side as WidgetStateBorderSide)
            .resolve(<WidgetState>{});
        expect(border?.color, neutral.withValues(alpha: 0.3));
        expect(
          theme.switchTheme.thumbColor?.resolve({}),
          neutral.withValues(alpha: 0.3),
        );
        expect(
          theme.switchTheme.trackColor?.resolve({}),
          neutral.withValues(alpha: 0.08),
        );
        expect(
          theme.switchTheme.trackOutlineColor?.resolve({}),
          neutral.withValues(alpha: 0.38),
        );
        for (final state in [WidgetState.selected, WidgetState.disabled]) {
          expect(
            (theme.checkboxTheme.side as WidgetStateBorderSide).resolve({
              state,
            }),
            isNull,
          );
          expect(theme.switchTheme.thumbColor?.resolve({state}), isNull);
          expect(theme.switchTheme.trackColor?.resolve({state}), isNull);
          expect(theme.switchTheme.trackOutlineColor?.resolve({state}), isNull);
        }
      });
    }
  }
}
