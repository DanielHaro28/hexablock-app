import 'dart:ui';

import 'package:hexa_variants/hexa_variants.dart';

import '../../theme/app_colors.dart';
import '../../theme/hexa_colors.dart';
import '../board/cell_painter.dart';

/// Draws a cell of the figure of Hexa Fit: empty, or in the color of the
/// piece that covers it (RN-HF-10).
final class FitCellPainter extends CellPainter<PieceId> {
  /// The painter of a level whose pieces have [colors], in their order,
  /// with the [palette] of the theme.
  const FitCellPainter(this.colors, this.palette);

  /// The colors of the theme.
  final HexaColors palette;

  /// The color of each piece of the level.
  final List<FitColor> colors;

  @override
  void paintCell(Canvas canvas, Path outline, PieceId? content) {
    final color = switch (content) {
      null => palette.cellEmpty,
      PieceId(:final value) => AppColors.piece(palette, colors[value].name),
    };
    canvas.drawPath(outline, Paint()..color = color);
  }
}
