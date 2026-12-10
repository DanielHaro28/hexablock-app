import 'dart:math' as math;

import 'package:flutter/widgets.dart';
import 'package:hexa_engine/hexa_engine.dart';

import '../../theme/app_colors.dart';
import '../../theme/app_sizes.dart';
import '../../theme/hexa_colors.dart';
import '../board/board_geometry.dart';
import '../board/cells_painter.dart';
import 'sort_cell_painter.dart';
import 'sort_disc_painter.dart';
import 'sort_move_timeline.dart';

/// Paints the active overlay phase of a [SortMoveTimeline]: placing bounce,
/// 3D flipping flying tiles on a parabolic arc with ground shadows, and
/// lifting/fading completed goal blocks (RNF-04).
final class SortAnimationPainter<C extends Coord> extends CustomPainter {
  /// Paints [timeline] at normalized [progress] (`0.0` to `1.0`).
  const SortAnimationPainter({
    required this.geometry,
    required this.timeline,
    required this.progress,
    required this.colors,
  });

  /// Geometry of the inclined board.
  final BoardGeometry<C> geometry;

  /// Pure temporal timeline of the turn.
  final SortMoveTimeline<C> timeline;

  /// Current normalized progress (`0.0` to `1.0`).
  final double progress;

  /// Theme palette.
  final HexaColors colors;

  @override
  void paint(Canvas canvas, Size size) {
    _paintPlacing(canvas);
    _paintFlying(canvas);
    _paintClearingGoal(canvas);
  }

  void _paintPlacing(Canvas canvas) {
    final placing = timeline.placingStackAt(progress);
    if (placing == null) return;
    final polygon = geometry.polygonOf(placing.cell, gap: CellsPainter.gap);
    final bounds = SortDiscPainter.polygonBounds(polygon);
    final cellHeight = bounds.height;
    final dropDy =
        -placing.dropFactor * cellHeight * AppSizes.sortPlaceDropShare;
    final center = bounds.center;

    canvas
      ..save()
      ..translate(0, dropDy);
    if (placing.scaleY != 1.0) {
      canvas
        ..translate(center.dx, center.dy)
        ..scale(1.0 + (1.0 - placing.scaleY) * 0.4, placing.scaleY)
        ..translate(-center.dx, -center.dy);
    }
    SortCellPainter(colors).paintPolygon(canvas, polygon, placing.stack);
    canvas.restore();
  }

  void _paintFlying(Canvas canvas) {
    final flying = timeline.flyingTilesAt(progress);
    if (flying.isEmpty) return;

    for (final tile in flying) {
      final fromPolygon = geometry.polygonOf(tile.from, gap: CellsPainter.gap);
      final toPolygon = geometry.polygonOf(tile.to, gap: CellsPainter.gap);
      final fromBounds = SortDiscPainter.polygonBounds(fromPolygon);
      final toBounds = SortDiscPainter.polygonBounds(toPolygon);
      final cellHeight = (fromBounds.height + toBounds.height) / 2;
      final thickness = cellHeight * AppSizes.sortDiscThicknessShare;

      final fromCenter = fromBounds.center;
      final toCenter = toBounds.center;
      final groundCenter = fromCenter + (toCenter - fromCenter) * tile.progress;

      // Ground shadow travels in a straight line between origin and destination.
      final centeredForShadow = SortDiscPainter.shiftPolygon(
        fromPolygon,
        groundCenter - fromCenter,
      );
      SortDiscPainter.paintShadow(
        canvas,
        centeredForShadow,
        colors,
        opacity: AppSizes.sortShadowOpacity * (1 - tile.arcFactor * 0.35),
        scale: 1 - tile.arcFactor * 0.15,
      );

      final startZ = SortDiscPainter.layerOffset(tile.fromLayer, cellHeight);
      final endZ = SortDiscPainter.layerOffset(tile.toLayer, cellHeight);
      final currentZ = startZ + (endZ - startZ) * tile.progress;
      final arcLift = tile.arcFactor * cellHeight * AppSizes.sortArcHeightShare;
      final airCenter = Offset(
        groundCenter.dx,
        groundCenter.dy - currentZ - arcLift,
      );

      // 3D flip around the flight axis using Canvas transforms (shape-agnostic).
      final flightAxis = toCenter - fromCenter;
      final flightAngle = flightAxis.distanceSquared > 0
          ? math.atan2(flightAxis.dy, flightAxis.dx)
          : 0.0;
      final cosFlip = math.cos(tile.flipAngle);
      final flipScaleY = cosFlip.abs().clamp(0.12, 1.0);
      final fillColor = AppColors.piece(tile.color.name);
      final shownColor = cosFlip >= 0
          ? fillColor
          : SortDiscPainter.darken(fillColor, AppSizes.sortSideDarken * 0.6);

      final localPolygon = SortDiscPainter.shiftPolygon(
        fromPolygon,
        -fromCenter,
      );
      canvas
        ..save()
        ..translate(airCenter.dx, airCenter.dy)
        ..rotate(flightAngle)
        ..scale(1.0, flipScaleY)
        ..rotate(-flightAngle);
      SortDiscPainter.paintDisc(
        canvas,
        localPolygon,
        shownColor,
        colors,
        thickness: thickness,
      );
      canvas.restore();
    }
  }

  void _paintClearingGoal(Canvas canvas) {
    final clearing = timeline.clearingGoalAt(progress);
    if (clearing == null || clearing.scale <= 0 || clearing.opacity <= 0) {
      return;
    }

    final polygon = geometry.polygonOf(clearing.cell, gap: CellsPainter.gap);
    final bounds = SortDiscPainter.polygonBounds(polygon);
    final cellHeight = bounds.height;
    final thickness = cellHeight * AppSizes.sortDiscThicknessShare;
    final liftDy =
        -clearing.liftProgress * cellHeight * AppSizes.sortGoalLiftShare;
    final fillColor = AppColors.piece(clearing.color.name);

    final topLayerOffset = SortDiscPainter.layerOffset(
      clearing.baseLayer + clearing.count - 1,
      cellHeight,
    );
    final pivot = Offset(bounds.center.dx, bounds.center.dy - topLayerOffset);

    canvas
      ..save()
      ..translate(0, liftDy)
      ..translate(pivot.dx, pivot.dy)
      ..scale(clearing.scale)
      ..translate(-pivot.dx, -pivot.dy);

    for (var i = 0; i < clearing.count; i++) {
      final layerDy = -SortDiscPainter.layerOffset(
        clearing.baseLayer + i,
        cellHeight,
      );
      final layerPoly = SortDiscPainter.shiftPolygon(
        polygon,
        Offset(0, layerDy),
      );
      SortDiscPainter.paintDisc(
        canvas,
        layerPoly,
        fillColor,
        colors,
        thickness: thickness,
        opacity: clearing.opacity,
      );
      if (i == clearing.count - 1 && clearing.flashOpacity > 0) {
        final topPath = Path()..addPolygon(layerPoly, true);
        canvas.drawPath(
          topPath,
          Paint()
            ..color = colors.surface.withValues(
              alpha: clearing.flashOpacity * clearing.opacity,
            ),
        );
      }
    }

    canvas.restore();
  }

  @override
  bool shouldRepaint(SortAnimationPainter<C> oldDelegate) =>
      oldDelegate.progress != progress ||
      oldDelegate.timeline != timeline ||
      oldDelegate.geometry != geometry ||
      oldDelegate.colors != colors;
}
