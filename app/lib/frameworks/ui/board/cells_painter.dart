import 'package:flutter/widgets.dart';
import 'package:hexa_engine/hexa_engine.dart';

import 'board_geometry.dart';
import 'cell_painter.dart';

/// Paints a set of cells with a variant's [CellPainter]: the board or a
/// piece, ordered back-to-front by ascending `centerOf(cell).dy`.
///
/// Cells listed in [hiddenCells] are drawn as empty (`null`) so an animated
/// overlay can draw their moving or transforming content without duplication.
final class CellsPainter<C extends Coord, TCell extends Object>
    extends CustomPainter {
  /// Paints [cells] laid out by [geometry], each with [contentOf].
  CellsPainter({
    required this.cells,
    required this.geometry,
    required this.contentOf,
    required this.painter,
    this.hiddenCells = const {},
  });

  /// The cells to paint.
  final Iterable<C> cells;

  /// Where each cell goes.
  final BoardGeometry<C> geometry;

  /// What each cell holds, or `null` if it is empty.
  final TCell? Function(C cell) contentOf;

  /// The variant's painter.
  final CellPainter<TCell> painter;

  /// Cells temporarily drawn as empty while animated in an overlay.
  final Set<C> hiddenCells;

  /// The gap between neighboring cells, as a fraction of a cell.
  static const double gap = 0.08;

  @override
  void paint(Canvas canvas, Size size) {
    for (final cell in geometry.sortedByDepth(cells)) {
      final content = hiddenCells.contains(cell) ? null : contentOf(cell);
      if (painter case final PolygonCellPainter<TCell> polygonPainter) {
        polygonPainter.paintPolygon(
          canvas,
          geometry.polygonOf(cell, gap: gap),
          content,
        );
      } else {
        painter.paintCell(canvas, geometry.outlineOf(cell, gap: gap), content);
      }
    }
  }

  @override
  bool shouldRepaint(CellsPainter<C, TCell> oldDelegate) => true;
}
