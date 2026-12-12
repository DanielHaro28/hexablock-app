import 'package:flutter/widgets.dart';
import 'package:hexa_engine/hexa_engine.dart';
import 'package:hexa_variants/hexa_variants.dart';

import '../../theme/hexa_colors.dart';
import '../board/board_geometry.dart';
import '../board/cell_painter.dart';
import '../board/cells_painter.dart';
import 'merge_move_timeline.dart';

/// Paints the active overlay phase of a [MergeMoveTimeline] onto the board
/// canvas using [cellPainter] and [BoardGeometry].
final class MergeAnimationPainter<C extends Coord> extends CustomPainter {
  /// Paints [timeline] at normalized [progress] (`0.0` to `1.0`).
  const MergeAnimationPainter({
    required this.geometry,
    required this.timeline,
    required this.progress,
    required this.cellPainter,
    required this.colors,
  });

  /// Geometry of the board.
  final BoardGeometry<C> geometry;

  /// Pure temporal timeline of the merge turn.
  final MergeMoveTimeline<C> timeline;

  /// Current normalized animation progress (`0.0` to `1.0`).
  final double progress;

  /// Painter for individual tiles (DIP).
  final CellPainter<Tile> cellPainter;

  /// Theme colors for flash highlights.
  final HexaColors colors;

  static const double _saveLayerPadding = 4;

  @override
  void paint(Canvas canvas, Size size) {
    _paintSliding(canvas);
    _paintVanishing(canvas);
    _paintPopping(canvas);
    _paintSpawning(canvas);
  }

  void _paintSliding(Canvas canvas) {
    for (final sliding in timeline.slidingTilesAt(progress)) {
      final fromCenter = geometry.centerOf(sliding.from);
      final toCenter = geometry.centerOf(sliding.to);
      final delta = (toCenter - fromCenter) * sliding.progress;
      final outline = geometry
          .outlineOf(sliding.from, gap: CellsPainter.gap)
          .shift(delta);
      cellPainter.paintCell(canvas, outline, sliding.tile);
    }
  }

  void _paintVanishing(Canvas canvas) {
    final layerPaint = Paint();
    for (final vanishing in timeline.vanishingTilesAt(progress)) {
      if (vanishing.scale <= 0 || vanishing.opacity <= 0) continue;
      final center = geometry.centerOf(vanishing.cell);
      final outline = geometry.outlineOf(vanishing.cell, gap: CellsPainter.gap);
      final bounds = outline.getBounds().inflate(_saveLayerPadding);
      layerPaint.color = colors.surface.withValues(alpha: vanishing.opacity);
      canvas
        ..saveLayer(bounds, layerPaint)
        ..translate(center.dx, center.dy)
        ..scale(vanishing.scale)
        ..translate(-center.dx, -center.dy);
      cellPainter.paintCell(canvas, outline, vanishing.tile);
      canvas.restore();
    }
  }

  void _paintPopping(Canvas canvas) {
    final flashPaint = Paint();
    for (final popping in timeline.poppingTilesAt(progress)) {
      final center = geometry.centerOf(popping.cell);
      final outline = geometry.outlineOf(popping.cell, gap: CellsPainter.gap);
      canvas
        ..save()
        ..translate(center.dx, center.dy)
        ..scale(popping.scale)
        ..translate(-center.dx, -center.dy);
      cellPainter.paintCell(canvas, outline, popping.tile);
      if (popping.flashOpacity > 0) {
        flashPaint.color = colors.surface.withValues(
          alpha: popping.flashOpacity,
        );
        canvas.drawPath(outline, flashPaint);
      }
      canvas.restore();
    }
  }

  void _paintSpawning(Canvas canvas) {
    final layerPaint = Paint();
    for (final spawning in timeline.spawningTilesAt(progress)) {
      if (spawning.scale <= 0 || spawning.opacity <= 0) continue;
      final center = geometry.centerOf(spawning.cell);
      final outline = geometry.outlineOf(spawning.cell, gap: CellsPainter.gap);
      final bounds = outline.getBounds().inflate(_saveLayerPadding);
      layerPaint.color = colors.surface.withValues(alpha: spawning.opacity);
      canvas
        ..saveLayer(bounds, layerPaint)
        ..translate(center.dx, center.dy)
        ..scale(spawning.scale)
        ..translate(-center.dx, -center.dy);
      cellPainter.paintCell(canvas, outline, spawning.tile);
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(MergeAnimationPainter<C> oldDelegate) =>
      oldDelegate.progress != progress ||
      oldDelegate.timeline != timeline ||
      oldDelegate.geometry != geometry ||
      oldDelegate.colors != colors;
}
