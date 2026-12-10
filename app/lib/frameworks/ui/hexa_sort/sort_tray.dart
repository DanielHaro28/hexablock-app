import 'package:flutter/widgets.dart';
import 'package:hexa_engine/hexa_engine.dart';
import 'package:hexa_variants/hexa_variants.dart';

import '../../theme/app_sizes.dart';
import '../../theme/hexa_colors.dart';
import '../board/shape_view.dart';
import '../board/topology_layout.dart';
import 'sort_cell_painter.dart';
import 'sort_keys.dart';

/// The tray of Hexa Sort: the one stack it offers (RN-HS-20; the design's
/// "next" stack is left out, REVISION-DISENO DIS-17).
///
/// The stack is drawn as one cell of the board, [cell], so it has the
/// board's cell shape. Placing it comes with HS-02.
final class SortTray<C extends Coord> extends StatelessWidget {
  /// The view of [stack], drawn on the outline of [cell] with [layout].
  const SortTray({
    required this.stack,
    required this.cell,
    required this.layout,
    super.key,
  });

  /// The stack the tray offers.
  final ColorStack stack;

  /// A cell of the board, for its outline.
  final C cell;

  /// Where the topology draws each cell.
  final TopologyLayout<C> layout;

  static const double _topHeadroom = 20;
  static const double _bottomHeadroom = 6;

  @override
  Widget build(BuildContext context) => Center(
    child: SizedBox(
      width: AppSizes.trayStack,
      height: AppSizes.trayStack + _topHeadroom + _bottomHeadroom,
      child: Padding(
        padding: const EdgeInsets.only(
          top: _topHeadroom,
          bottom: _bottomHeadroom,
        ),
        child: ShapeView<C, ColorStack>(
          key: SortKeys.tray,
          shape: Shape.fromCells([cell]),
          content: stack,
          layout: layout,
          verticalScale: AppSizes.sortVerticalScale,
          painter: SortCellPainter(HexaColors.of(context)),
        ),
      ),
    ),
  );
}
