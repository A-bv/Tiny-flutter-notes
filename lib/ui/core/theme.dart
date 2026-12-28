import 'package:flutter/material.dart';

/// The app's Material 3 theme, seeded from one brand colour.
///
/// Every colour in the app derives from this seed, so light and dark
/// modes — and their contrast — come for free and stay coherent. No
/// colour is ever hard-coded in a widget.
abstract final class AppTheme {
  // A field-notebook green: warm, calm, and distinct from the default blue.
  static const Color _seed = Color(0xFF356859);

  /// The light theme.
  static ThemeData light() => _themeFor(Brightness.light);

  /// The dark theme.
  static ThemeData dark() => _themeFor(Brightness.dark);

  static ThemeData _themeFor(Brightness brightness) {
    final scheme = ColorScheme.fromSeed(
      seedColor: _seed,
      brightness: brightness,
    );
    // A 2px outline shown only while a control holds keyboard focus, so the
    // focused control is clear to keyboard and switch users (WCAG 1.4.11).
    // Nothing changes on hover, press, or touch. Text and icon buttons are
    // transparent, so a green primary outline reads against the surface on
    // both sides. Filled buttons carry their own fill, where a touching
    // outline would blend in, so they use [FocusRing] instead, which holds
    // the outline clear of the fill with a gap.
    WidgetStateProperty<BorderSide?> focusOutline(Color color) =>
        WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.focused)
              ? BorderSide(color: color, width: 2)
              : null,
        );
    return ThemeData(
      colorScheme: scheme,
      scaffoldBackgroundColor: scheme.surface,
      appBarTheme: AppBarTheme(
        centerTitle: true,
        backgroundColor: scheme.surface,
        foregroundColor: scheme.onSurface,
        titleTextStyle: TextStyle(
          color: scheme.onSurface,
          fontSize: 20,
          fontWeight: FontWeight.w600,
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: ButtonStyle(side: focusOutline(scheme.primary)),
      ),
      iconButtonTheme: IconButtonThemeData(
        style: ButtonStyle(side: focusOutline(scheme.primary)),
      ),
    );
  }
}
