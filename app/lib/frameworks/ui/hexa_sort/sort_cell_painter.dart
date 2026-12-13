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
final class SortCellPainter extends CellPainter<ColorStack> {
  /// Paints cells using the active theme [colors].
  const SortCellPainter(this.colors);

  /// Active theme palette.
  final HexaColors colors;

  static const double _emptyStrokeFactor = 0.75;
  static const double _emptyStrokeAlpha = 0.35;
  static const int _maxLabelCache = 64;
  static final Map<(int, double, int), TextPainter> _labelCache = {};

  @override
  void paintPolygon(
    Canvas canvas,
    List<Offset> polygon,
    Path outline,
    ColorStack? content,
  ) {
    if (polygon.length < 3) return;
    if (content == null) {
      canvas
        ..drawPath(outline, Paint()..color = colors.cellEmpty)
        ..drawPath(
          outline,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = AppSizes.stackStrokeWidth * _emptyStrokeFactor
            ..color = colors.tileStroke.withValues(alpha: _emptyStrokeAlpha),
        );
      return;
    }

    final bounds = SortDiscPainter.polygonBounds(polygon);
    final cellHeight = bounds.height;
    final thickness = cellHeight * AppSizes.sortDiscThicknessShare;
    var topDy = 0.0;

    for (var i = 0; i < content.height; i++) {
      final dy = -SortDiscPainter.layerOffset(i, cellHeight);
      canvas
        ..save()
        ..translate(0, dy);
      SortDiscPainter.paintDisc(
        canvas,
        polygon,
        AppColors.piece(colors, content.tiles[i].name),
        colors,
        thickness: thickness,
        drawShadow: i == 0,
      );
      canvas.restore();
      topDy = dy;
    }

    final centroid = SortDiscPainter.polygonCentroid(polygon);
    paintHeightLabel(
      canvas,
      centroid + Offset(0, topDy),
      cellHeight,
      content.height,
      colors,
    );
  }

  /// Paints the stack height centered at [center] scaled by [cellHeight].
  static void paintHeightLabel(
    Canvas canvas,
    Offset center,
    double cellHeight,
    int height,
    HexaColors colors, {
    double opacity = 1.0,
  }) {
    if (opacity <= 0) return;
    final fontSize = cellHeight * AppSizes.stackHeightShare;
    final color = colors.ink.withValues(alpha: opacity);
    final key = (height, fontSize, color.toARGB32());
    var painter = _labelCache[key];
    if (painter == null) {
      if (_labelCache.length >= _maxLabelCache) {
        for (final cached in _labelCache.values) {
          cached.dispose();
        }
        _labelCache.clear();
      }
      painter = TextPainter(
        text: TextSpan(
          text: '$height',
          style: HexaTypography.subtitle.copyWith(
            color: color,
            fontSize: fontSize,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      _labelCache[key] = painter;
    }
    painter.paint(
      canvas,
      center - Offset(painter.width / 2, painter.height / 2),
    );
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
        Paint()..color = AppColors.piece(colors, content.topColor.name),
      )
      ..drawPath(
        outline,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = AppSizes.stackStrokeWidth
          ..color = colors.stackStroke,
      );
    final bounds = outline.getBounds();
    paintHeightLabel(
      canvas,
      bounds.center,
      bounds.height,
      content.height,
      colors,
    );
  }
}
