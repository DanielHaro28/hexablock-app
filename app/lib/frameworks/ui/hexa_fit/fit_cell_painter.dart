import 'dart:ui';

import '../../theme/app_colors.dart';
import '../../theme/hexa_colors.dart';
import '../board/cell_painter.dart';
import '../board/tile_symbol_painter.dart';

/// Draws a cell of the figure of Hexa Fit: empty, or in the color of the
/// piece that covers it (RN-HF-10, T-35).
final class FitCellPainter extends CellPainter<int> {
  /// The painter of a level whose pieces have [colors], in their order,
  /// with the [palette] of the theme.
  const FitCellPainter(this.colors, this.palette, this.symbols);

  /// The colors of the theme.
  final HexaColors palette;

  /// The symbol of each tile color.
  final TileSymbolPainter symbols;

  /// The color token name of each piece of the level.
  final List<String> colors;

  @override
  void paintCell(Canvas canvas, Path outline, int? content) =>
      _paint(canvas, outline, outline.getBounds().center, content);

  @override
  void paintPolygon(
    Canvas canvas,
    List<Offset> polygon,
    Path outline,
    int? content,
  ) => _paint(canvas, outline, TileSymbolPainter.centroidOf(polygon), content);

  void _paint(Canvas canvas, Path outline, Offset center, int? content) {
    final name = switch (content) {
      final pieceId? when pieceId >= 0 && pieceId < colors.length =>
        colors[pieceId],
      _ => null,
    };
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
