import 'package:flutter/widgets.dart';

import '../../../adapters/presentation/hexa_fit/fit_presentation_models.dart';
import '../../l10n/app_localizations.dart';
import '../board/board_drag_context.dart';
import '../board/board_geometry.dart';
import '../board/board_surface.dart';
import '../components/hexa_stat_chip.dart';
import 'fit_cell_painter.dart';
import 'fit_drag.dart';
import 'fit_dragged_piece.dart';
import 'fit_keys.dart';
import 'fit_modifier_icon.dart';

/// The pieces placed on the figure, which can be dragged (HF-04, T-35).
final class FitPlacedPieces extends StatelessWidget {
  /// The [board] with [boardSurface] and [extra], laid out as [geometry] says.
  const FitPlacedPieces({
    required this.extra,
    required this.boardSurface,
    required this.geometry,
    required this.drag,
    required this.painter,
    required this.onDragEnd,
    required this.board,
    super.key,
  });

  final FitExtraVisual extra;
  final BoardSurface<String, int> boardSurface;
  final BoardGeometry<String> geometry;
  final BoardDragContext<String> drag;
  final FitCellPainter painter;
  final VoidCallback onDragEnd;
  final Widget board;

  @override
  Widget build(BuildContext context) {
    final isFull = boardSurface.cells.every(
      (c) => boardSurface.cell(c) != null,
    );
    return Stack(
      children: [
        board,
        // A covered figure is a won game: nothing is left to correct.
        if (!isFull)
          for (final cell in boardSurface.cells)
            if (boardSurface.cell(cell) case final pieceId?)
              if (extra.pieceById(pieceId) case final piece?
                  when !piece.isAnchored)
                Positioned.fill(
                  child: ClipPath(
                    clipper: _CellClipper(geometry.outlineOf(cell)),
                    child: Draggable<FitDragged>(
                      data: FitDragged(pieceId, piece.cells, placed: true),
                      hitTestBehavior: HitTestBehavior.opaque,
                      onDragEnd: (_) => onDragEnd(),
                      dragAnchorStrategy: (_, _, _) =>
                          drag.dragOf(piece.cells).grip,
                      feedback: FitDraggedPiece(
                        cells: piece.cells,
                        pieceId: pieceId,
                        drag: drag,
                        painter: painter,
                      ),
                      child: const SizedBox.expand(),
                    ),
                  ),
                ),
        for (final piece in extra.pieces)
          if (piece.isAnchored && piece.anchorMarkerCellKey != null)
            _anchor(context, piece.id, piece.anchorMarkerCellKey!),
      ],
    );
  }

  Widget _anchor(BuildContext context, int index, String cellKey) {
    final center = geometry.centerOf(cellKey);
    const size = HexaStatChip.iconSize;
    return Positioned(
      left: center.dx - size / 2,
      top: center.dy - size / 2,
      child: Semantics(
        label: AppLocalizations.of(context).fitAnchoredPieceLabel,
        child: IgnorePointer(
          child: FitModifierIcon(
            FitModifierVisual.anchored,
            key: FitKeys.anchor(index),
            size: size,
          ),
        ),
      ),
    );
  }
}

final class _CellClipper extends CustomClipper<Path> {
  _CellClipper(this.outline);

  final Path outline;

  @override
  Path getClip(Size size) => outline;

  @override
  bool shouldReclip(_CellClipper oldClipper) => oldClipper.outline != outline;
}
