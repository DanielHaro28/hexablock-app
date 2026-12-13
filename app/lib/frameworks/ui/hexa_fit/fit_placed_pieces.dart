import 'package:flutter/widgets.dart';
import 'package:hexa_engine/hexa_engine.dart';
import 'package:hexa_variants/hexa_variants.dart';

import '../../l10n/app_localizations.dart';
import '../../theme/app_sizes.dart';
import '../../theme/hexa_colors.dart';
import '../board/board_drag_context.dart';
import '../board/board_geometry.dart';
import '../components/hexa_icon.dart';
import '../components/hexa_stat_chip.dart';
import 'fit_cell_painter.dart';
import 'fit_drag.dart';
import 'fit_dragged_piece.dart';
import 'fit_keys.dart';
import 'fit_modifier_icon.dart';

/// The pieces placed on the figure, which can be dragged (HF-04): taken off
/// the figure it goes back to the tray (RN-HF-32, 34) and over another place
/// of the figure it is moved (RN-HF-33). The drag is the one of the tray: the
/// piece follows the finger as large as the cells of the figure (D-92).
///
/// A transparent layer over the [board] with one target per covered cell,
/// cut to the shape of the cell so the neighbors are not covered; a drag
/// that starts on a cell takes the piece that covers it. An anchored piece
/// cannot be dragged and has an anchor on one of its cells (RN-HF-100).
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
          if (!state.pieces[value.value].isAnchored)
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
                      drag.dragOf(state.shapes[value.value].cells).grip,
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
      for (final (index, piece) in state.level.pieces.indexed)
        if (piece.isAnchored) _anchor(context, index),
      for (final piece in state.eye?.marked ?? <PieceId>{})
        _mark(context, piece),
    ],
  );

  /// The outline in red of the cells of [piece], which the Bee Eye found
  /// in no solution (RN-HF-91), with a warning sign so the color is not the
  /// only cue.
  Widget _mark(BuildContext context, PieceId piece) {
    final colors = HexaColors.of(context);
    final cells = [
      for (final MapEntry(:key, :value) in state.board.contents.entries)
        if (value == piece) key,
    ];
    const size = HexaStatChip.iconSize;
    return Positioned.fill(
      key: FitKeys.eyeMark(piece.value),
      child: IgnorePointer(
        child: Stack(
          children: [
            Positioned.fill(
              child: CustomPaint(
                painter: _MarkPainter(
                  [for (final cell in cells) geometry.outlineOf(cell)],
                  colors.coral,
                  colors.ink,
                ),
              ),
            ),
            if (cells.isNotEmpty)
              Positioned(
                left: geometry.centerOf(cells.first).dx - size / 2,
                top: geometry.centerOf(cells.first).dy - size / 2,
                child: HexaIcon(
                  HexaIconName.alert,
                  color: colors.ink,
                  size: size,
                ),
              ),
          ],
        ),
      ),
    );
  }

  /// The anchor of the piece [index], on the first of its cells in the
  /// reference solution, where it always is.
  Widget _anchor(BuildContext context, int index) {
    final piece = state.level.pieces[index];
    final center = geometry.centerOf(state.level.solution[piece.name]!.first);
    const size = HexaStatChip.iconSize;
    return Positioned(
      left: center.dx - size / 2,
      top: center.dy - size / 2,
      child: Semantics(
        label: AppLocalizations.of(context).fitAnchoredPieceLabel,
        child: IgnorePointer(
          child: FitModifierIcon(
            FitModifier.anchored,
            key: FitKeys.anchor(index),
            size: size,
          ),
        ),
      ),
    );
  }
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

/// The red border of the cells of a marked piece.
final class _MarkPainter extends CustomPainter {
  _MarkPainter(this.outlines, this.color, this.edge);

  final List<Path> outlines;
  final Color color;
  final Color edge;

  @override
  void paint(Canvas canvas, Size size) {
    // A dark edge under the red keeps it visible over a red piece.
    for (final (width, stroke) in [
      (AppSizes.eyeMarkEdge, edge),
      (AppSizes.eyeMarkStroke, color),
    ]) {
      final paint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeJoin = StrokeJoin.round
        ..strokeWidth = width
        ..color = stroke;
      for (final outline in outlines) {
        canvas.drawPath(outline, paint);
      }
    }
  }

  @override
  bool shouldRepaint(_MarkPainter oldDelegate) => true;
}
