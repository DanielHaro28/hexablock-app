import 'package:flutter/painting.dart';
import 'package:hexa_variants/hexa_variants.dart';

import '../../theme/app_colors.dart';
import '../../theme/app_sizes.dart';
import '../../theme/hexa_colors.dart';
import '../../theme/hexa_typography.dart';
import '../board/cell_painter.dart';
import 'sort_disc_painter.dart';

/// Draws a Hexa Sort cell on an inclined 2.5D board: empty cell outline, or
/// all layers of [ColorStack.tiles] extruded as 3D N-gon discs from bottom to
/// top with the stack height centered on the top face (RN-HS-01, RNF-04).
final class SortCellPainter implements PolygonCellPainter<ColorStack> {
  /// Paints cells using the active theme [colors].
  const SortCellPainter(this.colors);

  /// Active theme palette.
  final HexaColors colors;

  @override
  void paintPolygon(Canvas canvas, List<Offset> polygon, ColorStack? content) {
    if (polygon.length < 3) return;
    if (content == null) {
      final outline = Path()..addPolygon(polygon, true);
      canvas
        ..drawPath(outline, Paint()..color = colors.cellEmpty)
        ..drawPath(
          outline,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = AppSizes.stackStrokeWidth * 0.75
            ..color = colors.tileStroke.withValues(alpha: 0.35),
        );
      return;
    }

    final bounds = SortDiscPainter.polygonBounds(polygon);
    final cellHeight = bounds.height;
    final thickness = cellHeight * AppSizes.sortDiscThicknessShare;
    var topPolygon = polygon;

    for (var i = 0; i < content.height; i++) {
      final dy = -SortDiscPainter.layerOffset(i, cellHeight);
      final layerPolygon = SortDiscPainter.shiftPolygon(polygon, Offset(0, dy));
      SortDiscPainter.paintDisc(
        canvas,
        layerPolygon,
        AppColors.piece(content.tiles[i].name),
        colors,
        thickness: thickness,
        drawShadow: i == 0,
      );
      topPolygon = layerPolygon;
    }

    paintHeightLabel(
      canvas,
      SortDiscPainter.polygonBounds(topPolygon),
      content.height,
      colors,
    );
  }

  /// Paints the stack height centered inside [topBounds].
  static void paintHeightLabel(
    Canvas canvas,
    Rect topBounds,
    int height,
    HexaColors colors, {
    double opacity = 1.0,
  }) {
    if (opacity <= 0) return;
    final painter = TextPainter(
      text: TextSpan(
        text: '$height',
        style: HexaTypography.subtitle.copyWith(
          color: colors.ink.withValues(alpha: opacity),
          fontSize: topBounds.height * AppSizes.stackHeightShare,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    painter.paint(
      canvas,
      topBounds.center - Offset(painter.width / 2, painter.height / 2),
    );
    painter.dispose();
  }

  @override
  void paintCell(Canvas canvas, Path outline, ColorStack? content) {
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
    paintHeightLabel(canvas, outline.getBounds(), content.height, colors);
  }
}
