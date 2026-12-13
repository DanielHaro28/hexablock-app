import 'package:flutter/widgets.dart';

import '../board/board_drag_context.dart';
import '../board/cells_painter.dart';
import 'fit_cell_painter.dart';

/// The piece that follows the finger while it is dragged, from the tray or
/// from the figure: as large as the cells of the figure (HF-02, HF-04, T-35).
final class FitDraggedPiece extends StatelessWidget {
  /// The drawn [pieceId] with the [cells].
  const FitDraggedPiece({
    required this.cells,
    required this.pieceId,
    required this.drag,
    required this.painter,
    super.key,
  });

  /// Its cells in the orientation it has now.
  final List<String> cells;

  /// The piece, which gives the color.
  final int pieceId;

  /// How a dragged piece is drawn.
  final BoardDragContext<String> drag;

  /// What the cells are painted with.
  final FitCellPainter painter;

  @override
  Widget build(BuildContext context) {
    final dragged = drag.dragOf(cells);
    return CustomPaint(
      size: dragged.size,
      painter: CellsPainter<String, int>(
        cells: cells,
        geometry: dragged.geometry,
        contentOf: (_) => pieceId,
        painter: painter,
      ),
    );
  }
}
