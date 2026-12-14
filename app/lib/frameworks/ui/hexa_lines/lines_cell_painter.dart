import 'dart:ui';

import '../../../adapters/presentation/hexa_lines/lines_presentation_models.dart';
import '../../theme/app_colors.dart';
import '../../theme/hexa_colors.dart';
import '../board/cell_painter.dart';
import '../board/tile_symbol_painter.dart';

/// Draws a Hexa Lines cell: empty, or filled with its piece's color
/// (RN-HL-01, D-131).
final class LinesCellPainter extends CellPainter<LinesColorVisual> {
  /// The painter, with the [palette] of the theme.
  const LinesCellPainter(this.palette, this.symbols);

  /// The colors of the theme.
  final HexaColors palette;

  /// The symbol of each tile color.
  final TileSymbolPainter symbols;

  @override
  void paintCell(Canvas canvas, Path outline, LinesColorVisual? content) =>
      _paint(canvas, outline, outline.getBounds().center, content);

  @override
  void paintPolygon(
    Canvas canvas,
    List<Offset> polygon,
    Path outline,
    LinesColorVisual? content,
  ) => _paint(canvas, outline, TileSymbolPainter.centroidOf(polygon), content);

  void _paint(
    Canvas canvas,
    Path outline,
    Offset center,
    LinesColorVisual? content,
  ) {
    final name = content?.name;
    final color = name == null
        ? palette.cellEmpty
        : AppColors.piece(palette, name);
    canvas.drawPath(outline, Paint()..color = color);
    if (name != null) {
      symbols.paintOnCell(
        canvas,
        outline,
        center: center,
        colorName: name,
        ink: palette.ink,
      );
    }
  }
}
