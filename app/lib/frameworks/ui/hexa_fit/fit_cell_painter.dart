import 'dart:ui';

import '../../theme/app_colors.dart';
import '../../theme/hexa_colors.dart';
import '../board/cell_painter.dart';

/// Draws a cell of the figure of Hexa Fit: empty, or in the color of the
/// piece that covers it (RN-HF-10, T-35).
final class FitCellPainter extends CellPainter<int> {
  /// The painter of a level whose pieces have [colors], in their order,
  /// with the [palette] of the theme.
  const FitCellPainter(this.colors, this.palette);

  /// The colors of the theme.
  final HexaColors palette;

  /// The color token name of each piece of the level.
  final List<String> colors;

  @override
  void paintCell(Canvas canvas, Path outline, int? content) {
    final color = switch (content) {
      null => palette.cellEmpty,
      final pieceId when pieceId >= 0 && pieceId < colors.length =>
        AppColors.piece(palette, colors[pieceId]),
      _ => palette.cellEmpty,
    };
    canvas.drawPath(outline, Paint()..color = color);
  }
}
