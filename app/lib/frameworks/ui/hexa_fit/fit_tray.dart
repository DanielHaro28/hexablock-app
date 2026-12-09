import 'package:flutter/widgets.dart';
import 'package:hexa_engine/hexa_engine.dart' show Coord;
import 'package:hexa_variants/hexa_variants.dart';

import '../../l10n/app_localizations.dart';
import '../../theme/app_sizes.dart';
import '../../theme/hexa_colors.dart';
import '../../theme/hexa_metrics.dart';
import '../../theme/hexa_radii.dart';
import '../board/shape_view.dart';
import '../board/topology_layout.dart';
import 'fit_cell_painter.dart';
import 'fit_keys.dart';

/// The tray of Hexa Fit: every piece of the level in its order, in slots
/// side by side that scroll (RN-HF-20, DIS-14, component PieceTray). The
/// slot of a placed piece stays, empty, so the others do not move.
final class FitTray<C extends Coord> extends StatelessWidget {
  /// The tray of the game in [state].
  const FitTray({required this.state, required this.layout, super.key});

  /// The game, with the orientation of each piece.
  final FitState<C> state;

  /// Where the topology draws each cell.
  final TopologyLayout<C> layout;

  /// How much of a slot a piece may take.
  static const double _fill = 0.7;

  @override
  Widget build(BuildContext context) {
    final texts = AppLocalizations.of(context);
    final colors = HexaColors.of(context);
    final pieces = state.level.pieces;
    final painter = FitCellPainter([for (final piece in pieces) piece.color]);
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
            for (var index = 0; index < pieces.length; index++) ...[
              if (index > 0) const SizedBox(width: HexaSpacing.s8),
              Semantics(
                label: texts.fitPieceLabel(
                  index + 1,
                  pieces.length,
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
                      ? FractionallySizedBox(
                          widthFactor: _fill,
                          heightFactor: _fill,
                          child: ShapeView<C, PieceId>(
                            shape: state.shapes[index],
                            content: PieceId(index),
                            layout: layout,
                            painter: painter,
                          ),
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
