import 'package:flutter/widgets.dart';

import 'board_geometry.dart';
import 'cell_painter.dart';
import 'cells_painter.dart';
import 'topology_layout.dart';

/// A piece drawn on its own, as large as it fits: every cell of [cells]
/// holds [content] (for example, a piece of the tray).
final class ShapeView<C extends Object, TCell extends Object>
    extends StatelessWidget {
  /// The view of [cells] filled with [content].
  const ShapeView({
    required this.cells,
    required this.content,
    required this.layout,
    required this.painter,
    this.verticalScale = 1,
    super.key,
  });

  /// The cells of the piece.
  final Iterable<C> cells;

  /// What each cell holds.
  final TCell content;

  /// Where the topology draws each cell.
  final TopologyLayout<C> layout;

  /// What the variant draws inside a cell.
  final CellPainter<TCell> painter;

  /// Optional vertical foreshortening factor (`1.0` for flat 2D).
  final double verticalScale;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final size = constraints.biggest;
      return CustomPaint(
        size: size,
        painter: CellsPainter<C, TCell>(
          cells: cells,
          geometry: BoardGeometry.fit(
            layout,
            cells,
            size,
            verticalScale: verticalScale,
          ),
          contentOf: (_) => content,
          painter: painter,
        ),
      );
    },
  );
}
