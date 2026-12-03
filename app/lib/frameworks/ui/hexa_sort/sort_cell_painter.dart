import 'package:flutter/painting.dart';
import 'package:hexa_variants/hexa_variants.dart';

import '../../theme/app_colors.dart';
import '../../theme/app_sizes.dart';
import '../../theme/hexa_colors.dart';
import '../../theme/hexa_typography.dart';
import '../board/cell_painter.dart';

/// Draws a Hexa Sort cell: empty, or a stack in the color of its top tile
/// with its height in the middle (RN-HS-01, page 34 of the design).
///
/// The layers of the stack and the symbol of each color (RNF-51) come with
/// their stories; the cascade is animated frame by frame by the board
/// (`SortTransferFrames`, HS-03).
final class SortCellPainter implements CellPainter<ColorStack> {
  /// The painter.
  const SortCellPainter();

  @override
  void paintCell(Canvas canvas, Path outline, ColorStack? content) {
    // TODO(NAV-01): read it from the theme once there is more than one.
    const colors = HexaColors.crema;
    if (content == null) {
      canvas.drawPath(outline, Paint()..color = colors.cellEmpty);
      return;
    }
    canvas
      ..drawPath(
        outline,
        Paint()..color = AppColors.piece(content.topColor.name),
      )
      ..drawPath(
        outline,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = AppSizes.stackStrokeWidth
          ..color = colors.stackStroke,
      );
    final bounds = outline.getBounds();
    final height = TextPainter(
      text: TextSpan(
        text: '${content.height}',
        style: HexaTypography.subtitle.copyWith(
          color: colors.ink,
          fontSize: bounds.height * AppSizes.stackHeightShare,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    height.paint(
      canvas,
      bounds.center - Offset(height.width / 2, height.height / 2),
    );
    height.dispose();
  }
}
