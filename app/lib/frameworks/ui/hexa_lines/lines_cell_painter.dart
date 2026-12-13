import 'dart:ui';

import '../../../adapters/presentation/hexa_lines/lines_presentation_models.dart';
import '../../theme/app_colors.dart';
import '../../theme/hexa_colors.dart';
import '../board/cell_painter.dart';

/// Draws a Hexa Lines cell: empty, or filled with its piece's color
/// (RN-HL-01, D-131).
final class LinesCellPainter extends CellPainter<LinesColorVisual> {
  /// The painter, with the [palette] of the theme.
  const LinesCellPainter(this.palette);

  /// The colors of the theme.
  final HexaColors palette;

  @override
  void paintCell(Canvas canvas, Path outline, LinesColorVisual? content) {
    final color = switch (content) {
      null => palette.cellEmpty,
      LinesColorVisual(:final name) => AppColors.piece(palette, name),
    };
    canvas.drawPath(outline, Paint()..color = color);
  }
}
