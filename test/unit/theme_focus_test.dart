import 'dart:math';

import 'package:field_notes/ui/core/theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// Relative luminance of a colour, per WCAG 2.1.
double _luminance(Color c) {
  double channel(double v) =>
      v <= 0.03928 ? v / 12.92 : pow((v + 0.055) / 1.055, 2.4).toDouble();
  return 0.2126 * channel(c.r) + 0.7152 * channel(c.g) + 0.0722 * channel(c.b);
}

/// Contrast ratio between two colours, per WCAG 2.1 (1.0 to 21.0).
double _contrast(Color a, Color b) {
  final la = _luminance(a);
  final lb = _luminance(b);
  return (max(la, lb) + 0.05) / (min(la, lb) + 0.05);
}

void main() {
  for (final entry in {
    'light': AppTheme.light(),
    'dark': AppTheme.dark(),
  }.entries) {
    final mode = entry.key;
    final theme = entry.value;
    final scheme = theme.colorScheme;

    BorderSide? sideFor(ButtonStyle? style, Set<WidgetState> states) =>
        style?.side?.resolve(states);

    group('text and icon focus outline ($mode)', () {
      test('outlines 2px in the primary colour only on focus', () {
        final styles = [
          theme.textButtonTheme.style,
          theme.iconButtonTheme.style,
        ];
        for (final style in styles) {
          expect(
            sideFor(style, {WidgetState.focused}),
            BorderSide(color: scheme.primary, width: 2),
          );
          expect(sideFor(style, {}), isNull);
          expect(sideFor(style, {WidgetState.hovered}), isNull);
          expect(sideFor(style, {WidgetState.pressed}), isNull);
        }
      });

      test('the primary outline clears 3:1 on every surface it sits on', () {
        // These buttons are transparent, so the same colour touches the
        // outline on both sides: the app surface (app bar, new-note screen),
        // the dialog background (Cancel), and the card (a row's delete icon).
        final backgrounds = [
          scheme.surface,
          scheme.surfaceContainerHigh,
          scheme.surfaceContainerHighest,
        ];
        for (final background in backgrounds) {
          expect(
            _contrast(scheme.primary, background),
            greaterThanOrEqualTo(3),
            reason: 'primary on $background',
          );
        }
      });
    });
  }
}
