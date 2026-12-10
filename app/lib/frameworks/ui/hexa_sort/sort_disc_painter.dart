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
  static const double _compressionSlope = 0.25;
  static const double _shadowThicknessFactor = 1.15;
  static const double _sideEdgeStrokeWidth = 0.6;
  static const double _sideEdgeAlpha = 0.35;
  static const double _topHighlightAlpha = 0.22;
  static const int _maxDarkenCache = 64;
  static final Map<(int, double), Color> _darkenCache = {};

  /// Returns [color] darkened by [amount] in HSL lightness for the disc's
  /// side face.
  static Color darken(Color color, [double amount = AppSizes.sortSideDarken]) {
    final key = (color.toARGB32(), amount);
    if (_darkenCache[key] case final cached?) return cached;
    final hsl = HSLColor.fromColor(color);
    final darkened = hsl
        .withLightness((hsl.lightness - amount).clamp(0.0, 1.0))
        .toColor();
    if (_darkenCache.length >= _maxDarkenCache) _darkenCache.clear();
    _darkenCache[key] = darkened;
    return darkened;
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
      offset += linearStep / (1 + (i - start) * _compressionSlope);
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

  /// Vertex centroid (average of vertices) of [polygon].
  static Offset polygonCentroid(List<Offset> polygon) {
    if (polygon.isEmpty) return Offset.zero;
    var sx = 0.0;
    var sy = 0.0;
    for (final p in polygon) {
      sx += p.dx;
      sy += p.dy;
    }
    return Offset(sx / polygon.length, sy / polygon.length);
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
    final center = polygonCentroid(polygon);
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

  /// Draws a 3D disc from [polygon]: optional base shadow, extruded front-facing
  /// side walls darkened by [AppSizes.sortSideDarken], and top face with subtle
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
        offset: Offset(0, thickness * _shadowThicknessFactor),
      );
    }

    // Compute signed area to determine polygon winding so only front-facing
    // edges (outward normal +Y) are extruded.
    var signedArea = 0.0;
    for (var i = 0; i < n; i++) {
      final a = polygon[i];
      final b = polygon[(i + 1) % n];
      signedArea += a.dx * b.dy - b.dx * a.dy;
    }
    final windingSign = signedArea >= 0 ? -1.0 : 1.0;

    final sidePath = Path();
    var hasSides = false;
    for (var i = 0; i < n; i++) {
      final a = polygon[i];
      final b = polygon[(i + 1) % n];
      if ((b.dx - a.dx) * windingSign <= 0) continue;
      hasSides = true;
      sidePath
        ..moveTo(a.dx, a.dy)
        ..lineTo(b.dx, b.dy)
        ..lineTo(b.dx, b.dy + thickness)
        ..lineTo(a.dx, a.dy + thickness)
        ..close();
    }

    final paint = Paint();
    if (hasSides) {
      paint
        ..style = PaintingStyle.fill
        ..color = darken(fillColor).withValues(alpha: opacity);
      canvas.drawPath(sidePath, paint);
      paint
        ..style = PaintingStyle.stroke
        ..strokeWidth = _sideEdgeStrokeWidth
        ..color = colors.stackStroke.withValues(
          alpha: _sideEdgeAlpha * opacity,
        );
      canvas.drawPath(sidePath, paint);
    }

    final topPath = Path()..addPolygon(polygon, true);
    paint
      ..style = PaintingStyle.fill
      ..color = fillColor.withValues(alpha: opacity);
    canvas.drawPath(topPath, paint);
    paint.color = colors.tileHighlight.withValues(
      alpha: _topHighlightAlpha * opacity,
    );
    canvas.drawPath(topPath, paint);
    paint
      ..style = PaintingStyle.stroke
      ..strokeWidth = AppSizes.stackStrokeWidth
      ..color = colors.stackStroke.withValues(alpha: opacity);
    canvas.drawPath(topPath, paint);
  }
}
