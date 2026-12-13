import 'package:flutter/widgets.dart';
import 'package:hexa_engine/hexa_engine.dart' show Coord, Shape;
import 'package:hexa_variants/hexa_variants.dart';

import '../../l10n/app_localizations.dart';
import '../../theme/app_sizes.dart';
import '../../theme/hexa_colors.dart';
import '../../theme/hexa_metrics.dart';
import '../../theme/hexa_radii.dart';
import '../board/board_drag_context.dart';
import '../board/shape_view.dart';
import '../board/topology_layout.dart';
import '../components/hexa_stat_chip.dart';
import 'fit_cell_painter.dart';
import 'fit_drag.dart';
import 'fit_dragged_piece.dart';
import 'fit_keys.dart';
import 'fit_modifier_icon.dart';
import 'fit_turn.dart';

/// The tray of Hexa Fit: every piece of the level in its order, in slots
/// side by side that scroll (RN-HF-20, DIS-14, component PieceTray). The
/// slot of a placed piece stays, empty, so the others do not move.
///
/// Each piece in the tray can be dragged to the figure (HF-02): it follows
/// the finger, as large as the figure's cells and a little above it, and its
/// slot is empty meanwhile. If the move is not played, the piece is back in
/// its slot, because the slot is drawn from the state (RN-HF-34). [onDragEnd]
/// is called when the player lets go, wherever that is.
///
/// The piece the player touched last, by a tap or by starting to drag it,
/// is the [selected] one and has a colored border (HF-03): it is the one
/// «Rotar» turns. A piece that turns spins or fades in its slot, and one
/// that cannot turn has a lock (RN-HF-102).
final class FitTray<C extends Coord> extends StatelessWidget {
  /// The tray of the game in [state].
  const FitTray({
    required this.state,
    required this.layout,
    required this.drag,
    required this.onDragEnd,
    required this.selected,
    required this.onSelect,
    this.onTarget,
    super.key,
  });

  /// The game, with the orientation of each piece.
  final FitState<C> state;

  /// Where the topology draws each cell.
  final TopologyLayout<C> layout;

  /// How a dragged piece is drawn.
  final BoardDragContext<C> drag;

  /// Called when a drag ends.
  final VoidCallback onDragEnd;

  /// The piece the player touched last, or `null` (HF-03).
  final PieceId? selected;

  /// Called when the player taps a piece or starts to drag it.
  final ValueChanged<PieceId> onSelect;

  /// Takes a tap while a marked power waits for a piece; a drag still only
  /// selects, so placing a piece never spends the power (RN-POD-41).
  final ValueChanged<PieceId>? onTarget;

  @override
  Widget build(BuildContext context) {
    final texts = AppLocalizations.of(context);
    final colors = HexaColors.of(context);
    // The pieces of the level and the single cells of the melted ones; a
    // melted piece is not in the tray any more (RN-HF-93).
    final pieces = state.pieces;
    final visible = [
      for (var index = 0; index < pieces.length; index++)
        if (!state.melted.contains(PieceId(index))) index,
    ];
    final painter = FitCellPainter([
      for (final piece in pieces) piece.color,
    ], colors);
    final unplaced = state.tray.toSet();
    return SizedBox(
      height: AppSizes.fitSlot.height,
      // Not a lazy list: a level has at most 20 pieces, and a screen reader
      // finds all of them.
      child: SingleChildScrollView(
        key: FitKeys.tray,
        scrollDirection: Axis.horizontal,
        child: Row(
          children: [
            for (final (position, index) in visible.indexed) ...[
              if (position > 0) const SizedBox(width: HexaSpacing.s8),
              Semantics(
                label:
                    (!pieces[index].canRotate
                    ? texts.fitPieceNoRotateLabel
                    : texts.fitPieceLabel)(
                      position + 1,
                      visible.length,
                      pieces[index].shape.cells.length,
                    ),
                child: Container(
                  key: FitKeys.piece(index),
                  width: AppSizes.fitSlot.width,
                  height: AppSizes.fitSlot.height,
                  decoration: BoxDecoration(
                    color: colors.bg,
                    borderRadius: BorderRadius.circular(
                      HexaRadii.of(context).chip,
                    ),
                  ),
                  child: unplaced.contains(PieceId(index))
                      ? Stack(
                          children: [
                            Positioned.fill(
                              child: _Slot<C>(
                                piece: PieceId(index),
                                shape: state.shapes[index],
                                layout: layout,
                                drag: drag,
                                painter: painter,
                                onDragEnd: onDragEnd,
                                onSelect: () => onSelect(PieceId(index)),
                                onTap: () =>
                                    (onTarget ?? onSelect)(PieceId(index)),
                              ),
                            ),
                            if (!pieces[index].canRotate)
                              Positioned(
                                top: HexaSpacing.s4,
                                right: HexaSpacing.s4,
                                child: IgnorePointer(
                                  child: FitModifierIcon(
                                    FitModifier.noRotate,
                                    key: FitKeys.noRotate(index),
                                    size: HexaStatChip.iconSize,
                                  ),
                                ),
                              ),
                            if (selected == PieceId(index))
                              Positioned.fill(
                                child: IgnorePointer(
                                  child: DecoratedBox(
                                    key: FitKeys.selectedPiece,
                                    decoration: BoxDecoration(
                                      borderRadius: BorderRadius.circular(
                                        HexaRadii.of(context).chip,
                                      ),
                                      border: Border.all(
                                        color: colors.gameFit,
                                        width: HexaBorders.chip,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                          ],
                        )
                      : null,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// A piece of the tray that can be dragged to the figure (HF-02).
final class _Slot<C extends Coord> extends StatelessWidget {
  const _Slot({
    required this.piece,
    required this.shape,
    required this.layout,
    required this.drag,
    required this.painter,
    required this.onDragEnd,
    required this.onSelect,
    required this.onTap,
  });

  final VoidCallback onTap;
  final PieceId piece;
  final Shape<C> shape;
  final TopologyLayout<C> layout;
  final BoardDragContext<C> drag;
  final FitCellPainter painter;
  final VoidCallback onDragEnd;
  final VoidCallback onSelect;

  /// A tap or the start of a drag makes it the selected piece (HF-03).
  @override
  Widget build(BuildContext context) => GestureDetector(
    behavior: HitTestBehavior.opaque,
    onTap: onTap,
    child: _draggable(),
  );

  Widget _draggable() => Draggable<FitDragged<C>>(
    data: FitDragged(piece, shape),
    dragAnchorStrategy: (_, _, _) => drag.dragOf(shape.cells).grip,
    feedback: FitDraggedPiece(
      shape: shape,
      piece: piece,
      drag: drag,
      painter: painter,
    ),
    childWhenDragging: const SizedBox.expand(),
    onDragStarted: onSelect,
    onDragEnd: (_) => onDragEnd(),
    child: FitTurn<C>(
      index: piece.value,
      orientation: shape,
      child: FractionallySizedBox(
        widthFactor: AppSizes.fitPieceShare,
        heightFactor: AppSizes.fitPieceShare,
        child: ShapeView<C, PieceId>(
          cells: shape.cells,
          content: piece,
          layout: layout,
          painter: painter,
        ),
      ),
    ),
  );
}
