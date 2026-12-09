import 'dart:ui';

import 'package:flutter/widgets.dart';
import 'package:hexa_engine/hexa_engine.dart';
import 'package:hexa_variants/hexa_variants.dart';

import '../../theme/hexa_colors.dart';
import '../board/board_geometry.dart';
import '../board/cells_painter.dart';
import 'merge_cell_painter.dart';
import 'merge_move_timeline.dart';

/// Paints the active overlay phase of a [MergeMoveTimeline] onto the board
/// canvas using [MergeCellPainter] and [BoardGeometry].
final class MergeAnimationPainter<C extends Coord> extends CustomPainter {
  /// Paints [timeline] at normalized [progress] (`0.0` to `1.0`).
  const MergeAnimationPainter({
    required this.geometry,
    required this.timeline,
    required this.progress,
    required this.colors,
  });

  /// Geometry of the board.
  final BoardGeometry<C> geometry;

  /// Pure temporal timeline of the merge turn.
  final MergeMoveTimeline<C> timeline;

  /// Current normalized animation progress (`0.0` to `1.0`).
  final double progress;

  /// Theme colors for tiles and flash highlights.
  final HexaColors colors;

  @override
  void paint(Canvas canvas, Size size) {
    final cellPainter = MergeCellPainter(colors);
    _paintSliding(canvas, cellPainter);
    _paintPopping(canvas, cellPainter);
    _paintSpawning(canvas, cellPainter);
  }

  void _paintSliding(Canvas canvas, MergeCellPainter cellPainter) {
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

  void _paintPopping(Canvas canvas, MergeCellPainter cellPainter) {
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
        canvas.drawPath(
          outline,
          Paint()..color = colors.surface.withValues(alpha: popping.flashOpacity),
        );
      }
      canvas.restore();
    }
  }

  void _paintSpawning(Canvas canvas, MergeCellPainter cellPainter) {
    for (final spawning in timeline.spawningTilesAt(progress)) {
      if (spawning.scale <= 0 || spawning.opacity <= 0) continue;
      final center = geometry.centerOf(spawning.cell);
      final outline = geometry.outlineOf(spawning.cell, gap: CellsPainter.gap);
      final bounds = outline.getBounds().inflate(4);
      canvas
        ..saveLayer(
          bounds,
          Paint()..color = Color.fromRGBO(255, 255, 255, spawning.opacity),
        )
        ..translate(center.dx, center.dy)
        ..scale(spawning.scale)
        ..translate(-center.dx, -center.dy);
      cellPainter.paintCell(canvas, outline, spawning.tile);
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(MergeAnimationPainter<C> oldDelegate) =>
      oldDelegate.progress != progress || oldDelegate.timeline != timeline;
}
