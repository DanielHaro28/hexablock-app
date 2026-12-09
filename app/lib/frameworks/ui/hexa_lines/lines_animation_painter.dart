import 'package:flutter/widgets.dart';
import 'package:hexa_engine/hexa_engine.dart';
import 'package:hexa_variants/hexa_variants.dart';

import '../../theme/hexa_colors.dart';
import '../board/board_geometry.dart';
import '../board/cell_painter.dart';
import '../board/cells_painter.dart';
import 'lines_move_timeline.dart';

/// Paints the animated overlay for [LinesMoveTimeline]: soft placement pop,
/// staggered line-clear wave with glow, and streak highlight (`streak > 1`).
final class LinesAnimationPainter<C extends Coord> extends CustomPainter {
  /// Paints [timeline] at normalized [progress] (`0.0` to `1.0`).
  const LinesAnimationPainter({
    required this.geometry,
    required this.timeline,
    required this.progress,
    required this.cellPainter,
    required this.colors,
  });

  /// Geometry of the board.
  final BoardGeometry<C> geometry;

  /// Pure temporal timeline of the turn.
  final LinesMoveTimeline<C> timeline;

  /// Normalized progress (`0.0` to `1.0`).
  final double progress;

  /// Painter for individual cells (DIP).
  final CellPainter<PieceColor> cellPainter;

  /// Theme colors for fallback accent, glow and streak highlight.
  final HexaColors colors;

  @override
  void paint(Canvas canvas, Size size) {
    _paintPlacing(canvas);
    _paintClearing(canvas);
  }

  void _paintPlacing(Canvas canvas) {
    for (final placing in timeline.placingCellsAt(progress)) {
      final center = geometry.centerOf(placing.cell);
      final outline = geometry.outlineOf(placing.cell, gap: CellsPainter.gap);
      canvas
        ..save()
        ..translate(center.dx, center.dy)
        ..scale(placing.scale)
        ..translate(-center.dx, -center.dy);
      if (placing.color case final pieceColor?) {
        cellPainter.paintCell(canvas, outline, pieceColor);
      } else {
        canvas.drawPath(outline, Paint()..color = colors.gameLines);
      }
      canvas.restore();
    }
  }

  void _paintClearing(Canvas canvas) {
    final glowColor = timeline.hasStreakHighlight
        ? colors.star
        : colors.surface;
    for (final clearing in timeline.clearingCellsAt(progress)) {
      if (clearing.scale <= 0 || clearing.opacity <= 0) continue;
      final center = geometry.centerOf(clearing.cell);
      final outline = geometry.outlineOf(clearing.cell, gap: CellsPainter.gap);
      final bounds = outline.getBounds().inflate(4);
      canvas
        ..saveLayer(
          bounds,
          Paint()..color = Color.fromRGBO(255, 255, 255, clearing.opacity),
        )
        ..translate(center.dx, center.dy)
        ..scale(clearing.scale)
        ..translate(-center.dx, -center.dy);
      if (clearing.color case final pieceColor?) {
        cellPainter.paintCell(canvas, outline, pieceColor);
      } else {
        canvas.drawPath(outline, Paint()..color = colors.gameLines);
      }
      if (clearing.glowOpacity > 0) {
        canvas.drawPath(
          outline,
          Paint()..color = glowColor.withValues(alpha: clearing.glowOpacity),
        );
      }
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(LinesAnimationPainter<C> oldDelegate) =>
      oldDelegate.progress != progress ||
      oldDelegate.timeline != timeline ||
      oldDelegate.geometry != geometry ||
      oldDelegate.colors != colors;
}
