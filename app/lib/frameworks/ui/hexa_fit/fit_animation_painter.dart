import 'dart:math' as math;

import 'package:flutter/widgets.dart';
import 'package:hexa_engine/hexa_engine.dart';
import 'package:hexa_variants/hexa_variants.dart';

import '../../theme/hexa_colors.dart';
import '../board/board_geometry.dart';
import '../board/cell_painter.dart';
import '../board/cells_painter.dart';
import 'fit_move_timeline.dart';

/// Paints the animated overlay for [FitMoveTimeline]: placement snap bounce
/// and the completion shimmer wave sweeping across the finished figure.
final class FitAnimationPainter<C extends Coord> extends CustomPainter {
  /// Paints [timeline] at normalized [progress] (`0.0` to `1.0`).
  const FitAnimationPainter({
    required this.geometry,
    required this.timeline,
    required this.progress,
    required this.cellPainter,
    required this.themeColors,
  });

  /// Geometry of the figure.
  final BoardGeometry<C> geometry;

  /// Pure temporal timeline of the turn.
  final FitMoveTimeline<C> timeline;

  /// Normalized progress (`0.0` to `1.0`).
  final double progress;

  /// Painter for individual cells (DIP).
  final CellPainter<PieceId> cellPainter;

  /// Theme colors for shimmer highlights.
  final HexaColors themeColors;

  static const double _waveStart = -0.25;
  static const double _waveSpan = 1.5;
  static const double _bandWidth = 0.35;
  static const double _maxShimmerAlpha = 0.55;
  static final Expando<Map<Coord, double>> _normCache = Expando();

  @override
  void paint(Canvas canvas, Size size) {
    _paintSnap(canvas);
    _paintVictoryWave(canvas);
  }

  void _paintSnap(Canvas canvas) {
    for (final snapping in timeline.snappingCellsAt(progress)) {
      final center = geometry.centerOf(snapping.cell);
      final outline = geometry.outlineOf(snapping.cell, gap: CellsPainter.gap);
      canvas
        ..save()
        ..translate(center.dx, center.dy)
        ..scale(snapping.scale)
        ..translate(-center.dx, -center.dy);
      cellPainter.paintCell(canvas, outline, snapping.piece);
      canvas.restore();
    }
  }

  void _paintVictoryWave(Canvas canvas) {
    final waveT = timeline.victoryWaveProgressAt(progress);
    if (waveT == null) return;
    final cells = timeline.currentBoard.cells;
    if (cells.isEmpty) return;

    final normalized = _normCache[geometry] ??= _computeNormalized(cells);
    // Sweep front moves from _waveStart so every cell enters and exits cleanly.
    final waveFront = _waveStart + waveT * _waveSpan;
    final shimmerPaint = Paint();

    for (final cell in cells) {
      final norm = normalized[cell];
      if (norm == null) continue;
      final dist = (norm - waveFront).abs();
      if (dist >= _bandWidth) continue;
      final intensity = math.cos((dist / _bandWidth) * (math.pi / 2));
      final alpha = (intensity * _maxShimmerAlpha).clamp(0.0, _maxShimmerAlpha);
      final outline = geometry.outlineOf(cell, gap: CellsPainter.gap);
      shimmerPaint.color = themeColors.surface.withValues(alpha: alpha);
      canvas.drawPath(outline, shimmerPaint);
    }
  }

  Map<Coord, double> _computeNormalized(Iterable<C> cells) {
    // Project each cell center onto the top-left -> bottom-right diagonal so
    // the shimmer wave sweeps smoothly across any N-gon figure shape (RNF-04).
    final projections = <C, double>{};
    var minProj = double.infinity;
    var maxProj = double.negativeInfinity;
    for (final cell in cells) {
      final center = geometry.centerOf(cell);
      final proj = center.dx + center.dy;
      projections[cell] = proj;
      minProj = math.min(minProj, proj);
      maxProj = math.max(maxProj, proj);
    }
    final span = math.max(maxProj - minProj, 1.0);
    return {
      for (final MapEntry(:key, :value) in projections.entries)
        key: (value - minProj) / span,
    };
  }

  @override
  bool shouldRepaint(FitAnimationPainter<C> oldDelegate) =>
      oldDelegate.progress != progress ||
      oldDelegate.timeline != timeline ||
      oldDelegate.geometry != geometry ||
      oldDelegate.themeColors != themeColors;
}
