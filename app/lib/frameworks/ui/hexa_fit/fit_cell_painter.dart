import 'dart:ui';

import 'package:hexa_variants/hexa_variants.dart';

import '../../theme/app_colors.dart';
import '../../theme/hexa_colors.dart';
import '../board/cell_painter.dart';

/// Draws a cell of the figure of Hexa Fit: empty, or in the color of the
/// piece that covers it (RN-HF-10).
final class FitCellPainter implements CellPainter<PieceId> {
  /// The painter of a level whose pieces have [colors], in their order.
  const FitCellPainter(this.colors);

  /// The color of each piece of the level.
  final List<FitColor> colors;

  @override
  void paintCell(Canvas canvas, Path outline, PieceId? content) {
    final color = switch (content) {
      // TODO(NAV-01): read it from the theme once there is more than one.
      null => HexaColors.crema.cellEmpty,
      PieceId(:final value) => AppColors.piece(colors[value].name),
    };
    canvas.drawPath(outline, Paint()..color = color);
  }
}
