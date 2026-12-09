import 'package:hexa_engine/hexa_engine.dart';

import '../../theme/app_sizes.dart';
import 'board_geometry.dart';
import 'piece_drag.dart';
import 'topology_layout.dart';

/// What the tray and the board share during a game that drags pieces
/// (HL-02, HF-02): the board's geometry, once it is laid out, so a dragged
/// piece is as large as its cells. It knows no variant.
final class BoardDragContext<C extends Coord> {
  /// The context of a game drawn with [layout] on [topology].
  BoardDragContext(this.layout, this.topology);

  /// Where the topology draws each cell.
  final TopologyLayout<C> layout;

  /// The topology of the board.
  final GridTopology<C> topology;

  /// The board as it was last laid out, or `null` before that.
  ///
  /// The board writes it while it is laid out and the tray reads it only
  /// when a drag starts, so nothing has to rebuild when it changes. A drag
  /// that is going on when the board changes size keeps the size it started
  /// with.
  BoardGeometry<C>? board;

  /// How [shape] is drawn while it is dragged.
  PieceDrag<C> dragOf(Shape<C> shape) => PieceDrag(
    layout,
    topology,
    shape,
    board?.scale ?? AppSizes.fallbackCellScale,
  );
}
