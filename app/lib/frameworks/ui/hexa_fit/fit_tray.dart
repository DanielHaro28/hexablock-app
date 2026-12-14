import 'package:flutter/widgets.dart';

import '../../../adapters/presentation/hexa_fit/fit_presentation_models.dart';
import '../../l10n/app_localizations.dart';
import '../../theme/app_sizes.dart';
import '../../theme/hexa_colors.dart';
import '../../theme/hexa_metrics.dart';
import '../../theme/hexa_radii.dart';
import '../board/board_drag_context.dart';
import '../board/shape_view.dart';
import '../board/tile_symbol_scope.dart';
import '../board/topology_layout.dart';
import '../components/hexa_stat_chip.dart';
import 'fit_cell_painter.dart';
import 'fit_drag.dart';
import 'fit_dragged_piece.dart';
import 'fit_keys.dart';
import 'fit_modifier_icon.dart';
import 'fit_turn.dart';

/// The tray of Hexa Fit: every piece of the level in its order, in slots
/// side by side that scroll (RN-HF-20, DIS-14, T-35).
final class FitTray extends StatelessWidget {
  /// The tray of the game in [extra].
  const FitTray({
    this.onTarget,
    required this.extra,
    required this.layout,
    required this.drag,
    required this.onDragEnd,
    required this.selected,
    required this.onSelect,
    super.key,
  });

  /// The projected state of Hexa Fit.
  final FitExtraVisual extra;

  /// Where the topology draws each cell.
  final TopologyLayout<String> layout;

  /// How a dragged piece is drawn.
  final BoardDragContext<String> drag;

  /// Called when a drag ends.
  final VoidCallback onDragEnd;

  /// The piece id the player touched last, or `null` (HF-03).
  final int? selected;

  /// Called when the player taps a piece or starts to drag it.
  final ValueChanged<int> onSelect;
  final ValueChanged<int>? onTarget;

  @override
  Widget build(BuildContext context) {
    final texts = AppLocalizations.of(context);
    final colors = HexaColors.of(context);
    final visible = [
      for (final piece in extra.pieces)
        if (!piece.isMelted) piece,
    ];
    final painter = FitCellPainter(
      extra.pieceColors,
      colors,
      TileSymbolScope.painterOf(context),
    );
    return SizedBox(
      height: AppSizes.fitSlot.height,
      child: SingleChildScrollView(
        key: FitKeys.tray,
        scrollDirection: Axis.horizontal,
        child: Row(
          children: [
            for (final (position, piece) in visible.indexed) ...[
              if (position > 0) const SizedBox(width: HexaSpacing.s8),
              Semantics(
                label:
                    (!piece.canRotate
                    ? texts.fitPieceNoRotateLabel
                    : texts.fitPieceLabel)(
                      position + 1,
                      visible.length,
                      piece.cells.length,
                    ),
                child: Container(
                  key: FitKeys.piece(piece.id),
                  width: AppSizes.fitSlot.width,
                  height: AppSizes.fitSlot.height,
                  decoration: BoxDecoration(
                    color: colors.bg,
                    borderRadius: BorderRadius.circular(
                      HexaRadii.of(context).chip,
                    ),
                  ),
                  child: piece.isInTray
                      ? Stack(
                          children: [
                            Positioned.fill(
                              child: _Slot(
                                piece: piece,
                                layout: layout,
                                drag: drag,
                                painter: painter,
                                onDragEnd: onDragEnd,
                                onTap: () => (onTarget ?? onSelect)(piece.id),
                                onSelect: () => onSelect(piece.id),
                              ),
                            ),
                            if (!piece.canRotate)
                              Positioned(
                                top: HexaSpacing.s4,
                                right: HexaSpacing.s4,
                                child: IgnorePointer(
                                  child: FitModifierIcon(
                                    FitModifierVisual.noRotate,
                                    key: FitKeys.noRotate(piece.id),
                                    size: HexaStatChip.iconSize,
                                  ),
                                ),
                              ),
                            if (selected == piece.id)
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

final class _Slot extends StatelessWidget {
  const _Slot({
    required this.onTap,
    required this.piece,
    required this.layout,
    required this.drag,
    required this.painter,
    required this.onDragEnd,
    required this.onSelect,
  });

  final FitPieceVisual piece;
  final TopologyLayout<String> layout;
  final BoardDragContext<String> drag;
  final FitCellPainter painter;
  final VoidCallback onDragEnd;
  final VoidCallback onTap;
  final VoidCallback onSelect;

  @override
  Widget build(BuildContext context) => GestureDetector(
    behavior: HitTestBehavior.opaque,
    onTap: onTap,
    child: _draggable(),
  );

  Widget _draggable() => Draggable<FitDragged>(
    data: FitDragged(piece.id, piece.cells),
    dragAnchorStrategy: (_, _, _) => drag.dragOf(piece.cells).grip,
    feedback: FitDraggedPiece(
      cells: piece.cells,
      pieceId: piece.id,
      drag: drag,
      painter: painter,
    ),
    childWhenDragging: const SizedBox.expand(),
    onDragStarted: onSelect,
    onDragEnd: (_) => onDragEnd(),
    child: FitTurn(
      index: piece.id,
      cells: piece.cells,
      child: FractionallySizedBox(
        widthFactor: AppSizes.fitPieceShare,
        heightFactor: AppSizes.fitPieceShare,
        child: ShapeView<String, int>(
          cells: piece.cells,
          content: piece.id,
          layout: layout,
          painter: painter,
        ),
      ),
    ),
  );
}
