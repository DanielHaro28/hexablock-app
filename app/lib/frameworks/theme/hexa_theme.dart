import 'package:material_ui/material_ui.dart';

import 'hexa_colors.dart';
import 'hexa_metrics.dart';
import 'hexa_radii.dart';
import 'hexa_shadows.dart';
import 'hexa_typography.dart';

/// The Material theme of the app, built from the design system tokens
/// (D-148, D-152). The components read the tokens from its extensions.
abstract final class HexaTheme {
  /// The «Crema» theme, the default one.
  static ThemeData crema() => of(null);

  /// The theme of the look [look] of the shop, or «Crema» (RN-TND-20). Each
  /// one is another set of color tokens (D-152).
  static ThemeData of(String? look) {
    final colors = HexaColors.ofLook(look);
    final brightness = ThemeData.estimateBrightnessForColor(colors.bg);
    return ThemeData(
      brightness: brightness,
      scaffoldBackgroundColor: colors.bg,
      canvasColor: colors.bg,
      fontFamily: HexaTypography.textFamily,
      colorScheme: ColorScheme(
        brightness: brightness,
        primary: colors.primary,
        onPrimary: colors.ink,
        secondary: colors.secondary,
        onSecondary: colors.ink,
        surface: colors.surface,
        onSurface: colors.ink,
        error: colors.coral,
        onError: colors.ink,
      ),
      textTheme: const TextTheme(
        // All 15 roles: with a variable font, a role without its own style
        // would not set the `wght` axis. The design has fewer styles, so each
        // role takes the closest one.
        displayLarge: HexaTypography.display,
        displayMedium: HexaTypography.display,
        displaySmall: HexaTypography.title,
        headlineLarge: HexaTypography.title,
        headlineMedium: HexaTypography.title,
        headlineSmall: HexaTypography.subtitle,
        titleLarge: HexaTypography.title,
        titleMedium: HexaTypography.subtitle,
        titleSmall: HexaTypography.numberSm,
        bodyLarge: HexaTypography.bodyStrong,
        bodyMedium: HexaTypography.body,
        bodySmall: HexaTypography.note,
        labelLarge: HexaTypography.bodyStrong,
        labelMedium: HexaTypography.noteStrong,
        labelSmall: HexaTypography.label,
      ).apply(bodyColor: colors.ink, displayColor: colors.ink),
      iconTheme: IconThemeData(color: colors.ink, size: HexaSizes.icon),
      extensions: [colors, HexaRadii.standard, HexaShadows.standard],
    );
  }
}
