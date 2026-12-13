import 'package:flutter/widgets.dart';

import '../../../adapters/presentation/hexa_lines/lines_presentation_models.dart';
import '../../theme/hexa_colors.dart';
import '../board/board_geometry.dart';
import '../board/cell_painter.dart';
import '../board/cells_painter.dart';
import 'lines_move_timeline.dart';

/// Paints the animated overlay for [LinesMoveTimeline]: soft placement pop,
/// staggered line-clear wave with glow, and streak highlight (`streak > 1`).
final class LinesAnimationPainter extends CustomPainter {
  /// Paints [timeline] at normalized [progress] (`0.0` to `1.0`).
  const LinesAnimationPainter({
    required this.geometry,
    required this.timeline,
    required this.progress,
    required this.cellPainter,
    required this.colors,
  });

  /// Geometry of the board.
  final BoardGeometry<String> geometry;

  /// Pure temporal timeline of the turn.
  final LinesMoveTimeline timeline;

  /// Normalized progress (`0.0` to `1.0`).
  final double progress;

  /// Painter for individual cells (DIP).
  final CellPainter<LinesColorVisual> cellPainter;

  /// Theme colors for fallback accent, glow and streak highlight.
  final HexaColors colors;

  static const double _saveLayerPadding = 4;

  @override
  void paint(Canvas canvas, Size size) {
    _paintPlacing(canvas);
    _paintClearing(canvas);
  }

  void _paintPlacing(Canvas canvas) {
    final fallbackPaint = Paint()..color = colors.gameLines;
    for (final placing in timeline.placingCellsAt(progress)) {
      final center = geometry.centerOf(placing.cell);
      final outline = geometry.outlineOf(placing.cell, gap: CellsPainter.gap);
      canvas
        ..save()
        ..translate(center.dx, center.dy)
        ..scale(placing.scale)
        ..translate(-center.dx, -center.dy);
      if (placing.color case final pieceColor?) {
        cellPainter.paintPolygon(
          canvas,
          geometry.polygonOf(placing.cell, gap: CellsPainter.gap),
          outline,
          pieceColor,
        );
      } else {
        canvas.drawPath(outline, fallbackPaint);
      }
      canvas.restore();
    }
  }

  void _paintClearing(Canvas canvas) {
    final glowColor = timeline.hasStreakHighlight
        ? colors.star
        : colors.surface;
    final layerPaint = Paint();
    final fallbackPaint = Paint()..color = colors.gameLines;
    final glowPaint = Paint();
    for (final clearing in timeline.clearingCellsAt(progress)) {
      if (clearing.scale <= 0 || clearing.opacity <= 0) continue;
      final center = geometry.centerOf(clearing.cell);
      final outline = geometry.outlineOf(clearing.cell, gap: CellsPainter.gap);
      final bounds = outline.getBounds().inflate(_saveLayerPadding);
      layerPaint.color = colors.surface.withValues(alpha: clearing.opacity);
      canvas
        ..saveLayer(bounds, layerPaint)
        ..translate(center.dx, center.dy)
        ..scale(clearing.scale)
        ..translate(-center.dx, -center.dy);
      if (clearing.color case final pieceColor?) {
        cellPainter.paintPolygon(
          canvas,
          geometry.polygonOf(clearing.cell, gap: CellsPainter.gap),
          outline,
          pieceColor,
        );
      } else {
        canvas.drawPath(outline, fallbackPaint);
      }
      if (clearing.glowOpacity > 0) {
        glowPaint.color = glowColor.withValues(alpha: clearing.glowOpacity);
        canvas.drawPath(outline, glowPaint);
      }
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(LinesAnimationPainter oldDelegate) =>
      oldDelegate.progress != progress ||
      oldDelegate.timeline != timeline ||
      oldDelegate.geometry != geometry ||
      oldDelegate.colors != colors;
}
