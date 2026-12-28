import 'dart:math';

import 'package:field_notes/ui/core/focus_ring.dart';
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

BorderSide _ringSide(WidgetTester tester) {
  final box = tester
      .widgetList<DecoratedBox>(
        find.descendant(
          of: find.byType(FocusRing),
          matching: find.byType(DecoratedBox),
        ),
      )
      .first;
  final shape = (box.decoration as ShapeDecoration).shape as StadiumBorder;
  return shape.side;
}

void main() {
  testWidgets('outlines the control in onSurface only while it is focused', (
    tester,
  ) async {
    final node = FocusNode();
    addTearDown(node.dispose);
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.dark(),
        home: Scaffold(
          body: Center(
            child: FocusRing(
              child: FilledButton(
                focusNode: node,
                onPressed: () {},
                child: const Text('Save'),
              ),
            ),
          ),
        ),
      ),
    );

    // Resting: the outline is reserved but invisible, so nothing shifts later.
    expect(_ringSide(tester).color, Colors.transparent);
    expect(_ringSide(tester).width, 2);

    node.requestFocus();
    await tester.pump();

    final onSurface = AppTheme.dark().colorScheme.onSurface;
    expect(_ringSide(tester).color, onSurface);
    expect(_ringSide(tester).width, 2);
  });

  testWidgets('the focused outline keeps a gap from the button on every side', (
    tester,
  ) async {
    final node = FocusNode();
    addTearDown(node.dispose);
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.dark(),
        home: Scaffold(
          body: Center(
            child: FocusRing(
              child: FilledButton(
                focusNode: node,
                onPressed: () {},
                child: const Text('Save'),
              ),
            ),
          ),
        ),
      ),
    );
    node.requestFocus();
    await tester.pump();

    final ring = tester.getRect(
      find
          .descendant(
            of: find.byType(FocusRing),
            matching: find.byType(DecoratedBox),
          )
          .first,
    );
    final button = tester.getRect(find.byType(FilledButton));
    // 2px outline + 2px gap on every side. Fails when the padding sits outside
    // the outline and the outline shares the button's bounds (a hairline).
    expect(button.left - ring.left, greaterThanOrEqualTo(4));
    expect(ring.right - button.right, greaterThanOrEqualTo(4));
    expect(button.top - ring.top, greaterThanOrEqualTo(4));
    expect(ring.bottom - button.bottom, greaterThanOrEqualTo(4));
  });

  test('the onSurface outline clears 3:1 on every surface it sits on', () {
    // The gap holds the outline off the fill, so the background touches it on
    // both sides: the app surface, the dialog background, and a card.
    for (final theme in [AppTheme.light(), AppTheme.dark()]) {
      final scheme = theme.colorScheme;
      final backgrounds = [
        scheme.surface,
        scheme.surfaceContainerHigh,
        scheme.surfaceContainerHighest,
      ];
      for (final background in backgrounds) {
        expect(
          _contrast(scheme.onSurface, background),
          greaterThanOrEqualTo(3),
          reason: 'onSurface on $background',
        );
      }
    }
  });
}
