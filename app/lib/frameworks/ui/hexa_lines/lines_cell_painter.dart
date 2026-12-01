import 'dart:ui';

import 'package:hexa_variants/hexa_variants.dart';

import '../../theme/app_colors.dart';
import '../../theme/hexa_colors.dart';
import '../board/cell_painter.dart';

/// Draws a Hexa Lines cell: empty, or filled with its piece's color
/// (RN-HL-01, D-131).
final class LinesCellPainter implements CellPainter<PieceColor> {
  /// The painter.
  const LinesCellPainter();

  @override
  void paintCell(Canvas canvas, Path outline, PieceColor? content) {
    final color = switch (content) {
      // TODO(NAV-01): read it from the theme once there is more than one.
      null => HexaColors.crema.cellEmpty,
      PieceColor(:final name) => AppColors.piece(name),
    };
    canvas.drawPath(outline, Paint()..color = color);
  }
}
