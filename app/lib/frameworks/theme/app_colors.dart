import 'dart:ui';

import 'hexa_colors.dart';

/// How the game screens use color beyond the tokens of `HexaColors` (D-152):
/// the piece palette by the color names of the configuration (D-131) and the
/// preview of HL-02 (D-138).
abstract final class AppColors {
  /// The cells of a piece over a position where it does not fit (HL-02).
  /// The design does not draw it yet: @dicpc confirms it (D-66, D-138).
  static const invalidPreview = Color(0xB3E5675C);

  /// How opaque the cells of a piece over a valid position are (HL-02): the
  /// piece's own color at 45 %, the drop target of the design (HexCell).
  static const double previewOpacity = 0.45;

  /// A piece color whose name the palette does not know.
  static const unknownPiece = Color(0xFFB8B2AC);

  /// The color of a piece named [name] in the configuration: one of the 8
  /// pastels of the design system.
  static Color piece(String name) {
    const colors = HexaColors.crema;
    return switch (name) {
      'red' => colors.coral,
      'orange' => colors.peach,
      'yellow' => colors.butter,
      'green' => colors.sage,
      'teal' => colors.mint,
      'blue' => colors.sky,
      'purple' => colors.lilac,
      'pink' => colors.rose,
      _ => unknownPiece,
    };
  }
}
