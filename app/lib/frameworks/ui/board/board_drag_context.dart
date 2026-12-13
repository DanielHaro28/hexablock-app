import '../../theme/app_sizes.dart';
import 'board_geometry.dart';
import 'piece_drag.dart';
import 'topology_layout.dart';

/// What the tray and the board share during a game that drags pieces
/// (HL-02, HF-02): the board's geometry, once it is laid out, so a dragged
/// piece is as large as its cells. It knows no variant.
final class BoardDragContext<C extends Object> {
  /// The context of a game drawn with [layout] and anchored by [anchorOf].
  BoardDragContext(this.layout, {required this.anchorOf});

  /// Where the topology draws each cell.
  final TopologyLayout<C> layout;

  /// Selects the anchor cell of a dragged piece's [cells].
  final C Function(Iterable<C> cells) anchorOf;

  /// The board as it was last laid out, or `null` before that.
  ///
  /// The board writes it while it is laid out and the tray reads it only
  /// when a drag starts, so nothing has to rebuild when it changes. A drag
  /// that is going on when the board changes size keeps the size it started
  /// with.
  BoardGeometry<C>? board;

  /// How [cells] are drawn while dragged.
  PieceDrag<C> dragOf(Iterable<C> cells) => PieceDrag(
    layout,
    cells,
    anchorOf(cells),
    board?.scale ?? AppSizes.fallbackCellScale,
  );
}
