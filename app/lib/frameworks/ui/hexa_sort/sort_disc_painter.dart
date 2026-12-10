import 'dart:math' as math;

import 'package:flutter/painting.dart';

import '../../theme/app_sizes.dart';
import '../../theme/hexa_colors.dart';

/// Draws a single 3D extruded N-gon disc from any topology's screen
/// [polygon] vertices without assuming 6 sides or any coordinate type (RNF-04).
///
/// Shared by `SortCellPainter` (static board/tray stacks) and
/// `SortAnimationPainter` (placing, flying/flipping and clearing discs).
abstract final class SortDiscPainter {
  /// Returns [color] darkened by [amount] in HSL lightness for the disc's
  /// side face.
  static Color darken(Color color, [double amount = AppSizes.sortSideDarken]) {
    final hsl = HSLColor.fromColor(color);
    return hsl
        .withLightness((hsl.lightness - amount).clamp(0.0, 1.0))
        .toColor();
  }

  /// Vertical offset above the base cell for layer [index] (`0`-based), with
  /// smooth compression above [AppSizes.sortCompressionStart] so tall stacks
  /// remain legible without clipping.
  static double layerOffset(int index, double cellHeight) {
    if (index <= 0) return 0;
    final linearStep = cellHeight * AppSizes.sortLayerStepShare;
    const start = AppSizes.sortCompressionStart;
    if (index <= start) return index * linearStep;
    var offset = start * linearStep;
    for (var i = start; i < index; i++) {
      offset += linearStep / (1 + (i - start) * 0.25);
    }
    return offset;
  }

  /// Axis-aligned bounding box of [polygon].
  static Rect polygonBounds(List<Offset> polygon) {
    if (polygon.isEmpty) return Rect.zero;
    var left = double.infinity;
    var top = double.infinity;
    var right = double.negativeInfinity;
    var bottom = double.negativeInfinity;
    for (final p in polygon) {
      left = math.min(left, p.dx);
      top = math.min(top, p.dy);
      right = math.max(right, p.dx);
      bottom = math.max(bottom, p.dy);
    }
    return Rect.fromLTRB(left, top, right, bottom);
  }

  /// Shifts every vertex in [polygon] by [delta].
  static List<Offset> shiftPolygon(List<Offset> polygon, Offset delta) => [
    for (final p in polygon) p + delta,
  ];

  /// Draws a soft ground shadow matching [polygon] at [offset] and [scale].
  static void paintShadow(
    Canvas canvas,
    List<Offset> polygon,
    HexaColors colors, {
    double opacity = AppSizes.sortShadowOpacity,
    double scale = 1.0,
    Offset offset = Offset.zero,
  }) {
    if (polygon.length < 3 || opacity <= 0) return;
    final bounds = polygonBounds(polygon);
    final center = bounds.center;
    final shadowPath = Path()..addPolygon(polygon, true);
    canvas.save();
    if (offset != Offset.zero) {
      canvas.translate(offset.dx, offset.dy);
    }
    if (scale != 1.0) {
      canvas
        ..translate(center.dx, center.dy)
        ..scale(scale)
        ..translate(-center.dx, -center.dy);
    }
    canvas
      ..drawPath(
        shadowPath,
        Paint()..color = colors.ink.withValues(alpha: opacity),
      )
      ..restore();
  }

  /// Draws a 3D disc from [polygon]: optional base shadow, extruded side walls
  /// darkened by [AppSizes.sortSideDarken], and top face with subtle
  /// highlight and stroke.
  static void paintDisc(
    Canvas canvas,
    List<Offset> polygon,
    Color fillColor,
    HexaColors colors, {
    required double thickness,
    bool drawShadow = false,
    double opacity = 1.0,
  }) {
    final n = polygon.length;
    if (n < 3 || opacity <= 0) return;

    if (drawShadow) {
      paintShadow(
        canvas,
        polygon,
        colors,
        opacity: AppSizes.sortShadowOpacity * opacity,
        offset: Offset(0, thickness * 1.15),
      );
    }

    final sideColor = darken(fillColor).withValues(alpha: opacity);
    final sidePaint = Paint()..color = sideColor;
    final sideEdgePaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.6
      ..color = colors.stackStroke.withValues(alpha: 0.35 * opacity);

    // Extrude every edge downward to form the visible 3D side skirt.
    for (var i = 0; i < n; i++) {
      final a = polygon[i];
      final b = polygon[(i + 1) % n];
      final quad = Path()
        ..moveTo(a.dx, a.dy)
        ..lineTo(b.dx, b.dy)
        ..lineTo(b.dx, b.dy + thickness)
        ..lineTo(a.dx, a.dy + thickness)
        ..close();
      canvas
        ..drawPath(quad, sidePaint)
        ..drawPath(quad, sideEdgePaint);
    }

    final topPath = Path()..addPolygon(polygon, true);
    canvas
      ..drawPath(topPath, Paint()..color = fillColor.withValues(alpha: opacity))
      ..drawPath(
        topPath,
        Paint()..color = colors.tileHighlight.withValues(alpha: 0.22 * opacity),
      )
      ..drawPath(
        topPath,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = AppSizes.stackStrokeWidth
          ..color = colors.stackStroke.withValues(alpha: opacity),
      );
  }
}
