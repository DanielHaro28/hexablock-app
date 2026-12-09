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
    // Sweep front moves from -0.25 to 1.25 so every cell enters and exits cleanly.
    final waveFront = -0.25 + waveT * 1.5;
    const bandWidth = 0.35;

    for (final MapEntry(key: cell, value: proj) in projections.entries) {
      final norm = (proj - minProj) / span;
      final dist = (norm - waveFront).abs();
      if (dist >= bandWidth) continue;
      final intensity = math.cos((dist / bandWidth) * (math.pi / 2));
      final alpha = (intensity * 0.55).clamp(0.0, 0.55);
      final outline = geometry.outlineOf(cell, gap: CellsPainter.gap);
      canvas.drawPath(
        outline,
        Paint()..color = themeColors.surface.withValues(alpha: alpha),
      );
    }
  }

  @override
  bool shouldRepaint(FitAnimationPainter<C> oldDelegate) =>
      oldDelegate.progress != progress ||
      oldDelegate.timeline != timeline ||
      oldDelegate.geometry != geometry ||
      oldDelegate.themeColors != themeColors;
}
