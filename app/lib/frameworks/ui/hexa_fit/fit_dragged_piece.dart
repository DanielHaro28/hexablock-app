import 'package:flutter/widgets.dart';
import 'package:hexa_engine/hexa_engine.dart' show Coord, Shape;
import 'package:hexa_variants/hexa_variants.dart';

import '../board/board_drag_context.dart';
import '../board/cells_painter.dart';
import 'fit_cell_painter.dart';

/// The piece that follows the finger while it is dragged, from the tray or
/// from the figure: as large as the cells of the figure (HF-02, HF-04).
final class FitDraggedPiece<C extends Coord> extends StatelessWidget {
  /// The drawn [piece] with the cells [shape].
  const FitDraggedPiece({
    required this.shape,
    required this.piece,
    required this.drag,
    required this.painter,
    super.key,
  });

  /// Its cells in the orientation it has now.
  final Shape<C> shape;

  /// The piece, which gives the color.
  final PieceId piece;

  /// How a dragged piece is drawn.
  final BoardDragContext<C> drag;

  /// What the cells are painted with.
  final FitCellPainter painter;

  @override
  Widget build(BuildContext context) {
    final dragged = drag.dragOf(shape.cells);
    return CustomPaint(
      size: dragged.size,
      painter: CellsPainter<C, PieceId>(
        cells: shape.cells,
        geometry: dragged.geometry,
        contentOf: (_) => piece,
        painter: painter,
      ),
    );
  }
}
