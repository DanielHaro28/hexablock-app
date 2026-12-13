import 'package:flutter/painting.dart';

import '../../../adapters/presentation/hexa_sort/sort_presentation_models.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_sizes.dart';
import '../../theme/hexa_colors.dart';
import '../../theme/hexa_typography.dart';
import '../board/cell_painter.dart';
import '../board/tile_symbol_painter.dart';
import 'sort_disc_painter.dart';

/// Draws a Hexa Sort cell on an inclined 2.5D board (RN-HS-01, RNF-04, T-35).
final class SortCellPainter extends CellPainter<SortStackVisual> {
  /// Paints cells using the active theme [colors].
  const SortCellPainter(this.colors, this.symbols);

  /// Active theme palette.
  final HexaColors colors;

  /// The symbol of each tile color.
  final TileSymbolPainter symbols;

  static const double _emptyStrokeFactor = 0.75;
  static const double _emptyStrokeAlpha = 0.35;
  static const int _maxLabelCache = 64;
  static final Map<(int, double, int), TextPainter> _labelCache = {};

  @override
  void paintPolygon(
    Canvas canvas,
    List<Offset> polygon,
    Path outline,
    SortStackVisual? content,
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
    _paintTop(canvas, centroid + Offset(0, topDy), cellHeight, content);
  }

  /// The symbol of the top color and, under it, the height of the stack, on
  /// the top disc centered at [center].
  void _paintTop(
    Canvas canvas,
    Offset center,
    double cellHeight,
    SortStackVisual content,
  ) {
    paintSymbol(
      canvas,
      center,
      cellHeight,
      content.topColor.name,
      colors,
      symbols,
    );
    paintHeightLabel(
      canvas,
      center + Offset(0, cellHeight * AppSizes.sortHeightDropShare),
      cellHeight,
      content.height,
      colors,
    );
  }

  /// Paints the symbol of [colorName] on a disc centered at [center], scaled
  /// by [cellHeight] and by [scale] while the disc flips.
  static void paintSymbol(
    Canvas canvas,
    Offset center,
    double cellHeight,
    String colorName,
    HexaColors colors,
    TileSymbolPainter symbols, {
    double scale = 1,
  }) => symbols.paint(
    canvas,
    center:
        center - Offset(0, cellHeight * AppSizes.sortSymbolRiseShare * scale),
    size: cellHeight * AppSizes.sortSymbolShare * scale,
    colorName: colorName,
    ink: colors.ink,
  );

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
  void paintCell(Canvas canvas, Path outline, SortStackVisual? content) {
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
    _paintTop(canvas, bounds.center, bounds.height, content);
  }
}
