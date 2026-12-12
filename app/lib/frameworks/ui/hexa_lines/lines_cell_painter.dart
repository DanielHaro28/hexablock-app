import 'dart:ui';

import 'package:hexa_variants/hexa_variants.dart';

import '../../theme/app_colors.dart';
import '../../theme/hexa_colors.dart';
import '../board/cell_painter.dart';

/// Draws a Hexa Lines cell: empty, or filled with its piece's color
/// (RN-HL-01, D-131).
final class LinesCellPainter extends CellPainter<PieceColor> {
  /// The painter, with the [palette] of the theme.
  const LinesCellPainter(this.palette);

  /// The colors of the theme.
  final HexaColors palette;

  @override
  void paintCell(Canvas canvas, Path outline, PieceColor? content) {
    final color = switch (content) {
      null => palette.cellEmpty,
      PieceColor(:final name) => AppColors.piece(palette, name),
    };
    canvas.drawPath(outline, Paint()..color = color);
  }
}
