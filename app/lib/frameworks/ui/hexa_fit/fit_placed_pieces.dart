import 'package:flutter/widgets.dart';
import 'package:hexa_engine/hexa_engine.dart';
import 'package:hexa_variants/hexa_variants.dart';

import '../board/board_drag_context.dart';
import '../board/board_geometry.dart';
import 'fit_cell_painter.dart';
import 'fit_drag.dart';
import 'fit_dragged_piece.dart';

/// The pieces placed on the figure, which can be dragged (HF-04): taken off
/// the figure it goes back to the tray (RN-HF-32, 34) and over another place
/// of the figure it is moved (RN-HF-33). The drag is the one of the tray: the
/// piece follows the finger as large as the cells of the figure (D-92).
///
/// A transparent layer over the [board] with one target per covered cell,
/// cut to the shape of the cell so the neighbors are not covered; a drag
/// that starts on a cell takes the piece that covers it.
final class FitPlacedPieces<C extends Coord> extends StatelessWidget {
  /// The [board] of [state], laid out as [geometry] says.
  const FitPlacedPieces({
    required this.state,
    required this.geometry,
    required this.drag,
    required this.painter,
    required this.onDragEnd,
    required this.board,
    super.key,
  });

  /// The game, with the cells each piece covers and its orientation.
  final FitState<C> state;

  /// Where each cell of the figure is.
  final BoardGeometry<C> geometry;

  /// How a dragged piece is drawn.
  final BoardDragContext<C> drag;

  /// What the cells are painted with.
  final FitCellPainter painter;

  /// Called when a drag ends, wherever that is.
  final VoidCallback onDragEnd;

  /// The drawn figure.
  final Widget board;

  @override
  Widget build(BuildContext context) => Stack(
    children: [
      board,
      // A covered figure is a won game: nothing is left to correct.
      if (!state.board.isFull)
        for (final MapEntry(:key, :value) in state.board.contents.entries)
          Positioned.fill(
            child: ClipPath(
              clipper: _CellClipper(geometry.outlineOf(key)),
              child: Draggable<FitDragged<C>>(
                data: FitDragged(
                  value,
                  state.shapes[value.value],
                  placed: true,
                ),
                hitTestBehavior: HitTestBehavior.opaque,
                onDragEnd: (_) => onDragEnd(),
                dragAnchorStrategy: (_, _, _) =>
                    drag.dragOf(state.shapes[value.value]).grip,
                feedback: FitDraggedPiece(
                  shape: state.shapes[value.value],
                  piece: value,
                  drag: drag,
                  painter: painter,
                ),
                child: const SizedBox.expand(),
              ),
            ),
          ),
    ],
  );
}

/// Cuts a widget to the outline of one cell, which a hit test respects.
final class _CellClipper extends CustomClipper<Path> {
  _CellClipper(this.outline);

  final Path outline;

  @override
  Path getClip(Size size) => outline;

  @override
  bool shouldReclip(_CellClipper oldClipper) => oldClipper.outline != outline;
}
