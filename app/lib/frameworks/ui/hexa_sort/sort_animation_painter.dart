import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import '../../../adapters/presentation/hexa_sort/sort_presentation_models.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_sizes.dart';
import '../../theme/hexa_colors.dart';
import '../board/board_geometry.dart';
import '../board/cell_painter.dart';
import '../board/cells_painter.dart';
import '../board/tile_symbol_painter.dart';
import 'sort_cell_painter.dart';
import 'sort_disc_painter.dart';
import 'sort_move_timeline.dart';

/// Paints the active overlay phase of a [SortMoveTimeline]: placing bounce,
/// 3D flipping flying tiles on a parabolic arc with ground shadows, and
/// lifting/fading completed goal blocks (RNF-04, T-35).
final class SortAnimationPainter extends CustomPainter {
  /// Paints [timeline] at normalized [progress] (`0.0` to `1.0`).
  const SortAnimationPainter({
    required this.geometry,
    required this.timeline,
    required this.progress,
    required this.cellPainter,
    required this.colors,
    required this.symbols,
  });

  /// Geometry of the inclined board.
  final BoardGeometry<String> geometry;

  /// Pure temporal timeline of the turn.
  final SortMoveTimeline timeline;

  /// Current normalized progress (`0.0` to `1.0`).
  final double progress;

  /// Painter for stacks (DIP).
  final CellPainter<SortStackVisual> cellPainter;

  /// Theme palette.
  final HexaColors colors;

  /// The symbol of each tile color.
  final TileSymbolPainter symbols;

  static const double _squashExpandFactor = 0.4;
  static const double _shadowArcFade = 0.35;
  static const double _shadowArcShrink = 0.15;
  static const double _minFlipScale = 0.12;
  static const double _backfaceDarkenFactor = 0.6;
  static const double _goalLayerPad = 24;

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
    final outline = geometry.outlineOf(placing.cell, gap: CellsPainter.gap);
    final bounds = SortDiscPainter.polygonBounds(polygon);
    final cellHeight = bounds.height;
    final dropDy =
        -placing.dropFactor * cellHeight * AppSizes.sortPlaceDropShare;
    final center = geometry.centerOf(placing.cell);

    canvas
      ..save()
      ..translate(0, dropDy);
    if (placing.scaleY != 1.0) {
      canvas
        ..translate(center.dx, center.dy)
        ..scale(
          1.0 + (1.0 - placing.scaleY) * _squashExpandFactor,
          placing.scaleY,
        )
        ..translate(-center.dx, -center.dy);
    }
    cellPainter.paintPolygon(canvas, polygon, outline, placing.stack);
    canvas.restore();
  }

  void _paintFlying(Canvas canvas) {
    final flying = timeline.flyingTilesAt(progress);
    if (flying.isEmpty) return;

    final prepared = <_PreparedFlyingTile>[];
    for (final tile in flying) {
      final fromPolygon = geometry.polygonOf(tile.from, gap: CellsPainter.gap);
      final toPolygon = geometry.polygonOf(tile.to, gap: CellsPainter.gap);
      final fromBounds = SortDiscPainter.polygonBounds(fromPolygon);
      final toBounds = SortDiscPainter.polygonBounds(toPolygon);
      final cellHeight = (fromBounds.height + toBounds.height) / 2;
      final thickness = cellHeight * AppSizes.sortDiscThicknessShare;

      final fromCenter = geometry.centerOf(tile.from);
      final toCenter = geometry.centerOf(tile.to);
      final groundCenter = fromCenter + (toCenter - fromCenter) * tile.progress;

      final cosFlip = math.cos(tile.flipAngle);
      final basePolygon = cosFlip >= 0 ? fromPolygon : toPolygon;
      final baseCenter = cosFlip >= 0 ? fromCenter : toCenter;

      final shadowPolygon = SortDiscPainter.shiftPolygon(
        basePolygon,
        groundCenter - baseCenter,
      );
      SortDiscPainter.paintShadow(
        canvas,
        shadowPolygon,
        colors,
        opacity:
            AppSizes.sortShadowOpacity * (1 - tile.arcFactor * _shadowArcFade),
        scale: 1 - tile.arcFactor * _shadowArcShrink,
      );

      final startZ = SortDiscPainter.layerOffset(tile.fromLayer, cellHeight);
      final endZ = SortDiscPainter.layerOffset(tile.toLayer, cellHeight);
      final currentZ = startZ + (endZ - startZ) * tile.progress;
      final arcLift = tile.arcFactor * cellHeight * AppSizes.sortArcHeightShare;
      final airCenter = Offset(
        groundCenter.dx,
        groundCenter.dy - currentZ - arcLift,
      );

      final flightAxis = toCenter - fromCenter;
      final flightAngle = flightAxis.distanceSquared > 0
          ? math.atan2(flightAxis.dy, flightAxis.dx)
          : 0.0;
      final flipScale = cosFlip.abs().clamp(_minFlipScale, 1.0);
      final u = Offset(math.cos(flightAngle), math.sin(flightAngle));
      final v = Offset(-u.dy, u.dx);

      final flippedPolygon = <Offset>[
        for (final vertex in basePolygon)
          () {
            final local = vertex - baseCenter;
            final along = local.dx * u.dx + local.dy * u.dy;
            final perp = local.dx * v.dx + local.dy * v.dy;
            return airCenter + u * (along * flipScale) + v * perp;
          }(),
      ];

      final fillColor = AppColors.piece(colors, tile.color.name);
      final shownColor = cosFlip >= 0
          ? fillColor
          : SortDiscPainter.darken(
              fillColor,
              AppSizes.sortSideDarken * _backfaceDarkenFactor,
            );

      prepared.add(
        _PreparedFlyingTile(
          colorName: tile.color.name,
          center: airCenter,
          cellHeight: cellHeight,
          flipScale: flipScale,
          polygon: flippedPolygon,
          color: shownColor,
          thickness: thickness,
          groundY: groundCenter.dy,
          altitude: currentZ + arcLift,
          toLayer: tile.toLayer,
        ),
      );
    }

    prepared.sort((a, b) {
      final byY = a.groundY.compareTo(b.groundY);
      if (byY != 0) return byY;
      final byAlt = a.altitude.compareTo(b.altitude);
      if (byAlt != 0) return byAlt;
      return a.toLayer.compareTo(b.toLayer);
    });

    for (final disc in prepared) {
      SortDiscPainter.paintDisc(
        canvas,
        disc.polygon,
        disc.color,
        colors,
        thickness: disc.thickness,
      );
      SortCellPainter.paintSymbol(
        canvas,
        disc.center,
        disc.cellHeight,
        disc.colorName,
        colors,
        symbols,
        scale: disc.flipScale,
      );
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
    final fillColor = AppColors.piece(colors, clearing.color.name);

    final topLayerOffset = SortDiscPainter.layerOffset(
      clearing.baseLayer + clearing.count - 1,
      cellHeight,
    );
    final cellCenter = geometry.centerOf(clearing.cell);
    final pivot = Offset(cellCenter.dx, cellCenter.dy - topLayerOffset);

    final layerBounds = Rect.fromLTRB(
      bounds.left - _goalLayerPad,
      bounds.top - topLayerOffset - _goalLayerPad + liftDy,
      bounds.right + _goalLayerPad,
      bounds.bottom + thickness + _goalLayerPad + liftDy,
    );

    canvas
      ..saveLayer(
        layerBounds,
        Paint()..color = colors.surface.withValues(alpha: clearing.opacity),
      )
      ..translate(0, liftDy)
      ..translate(pivot.dx, pivot.dy)
      ..scale(clearing.scale)
      ..translate(-pivot.dx, -pivot.dy);

    final flashPaint = Paint();
    for (var i = 0; i < clearing.count; i++) {
      final layerDy = -SortDiscPainter.layerOffset(
        clearing.baseLayer + i,
        cellHeight,
      );
      canvas
        ..save()
        ..translate(0, layerDy);
      SortDiscPainter.paintDisc(
        canvas,
        polygon,
        fillColor,
        colors,
        thickness: thickness,
      );
      final isTop = i == clearing.count - 1;
      if (isTop) {
        SortCellPainter.paintSymbol(
          canvas,
          SortDiscPainter.polygonCentroid(polygon),
          cellHeight,
          clearing.color.name,
          colors,
          symbols,
        );
      }
      if (isTop && clearing.flashOpacity > 0) {
        final topPath = Path()..addPolygon(polygon, true);
        flashPaint.color = colors.surface.withValues(
          alpha: clearing.flashOpacity,
        );
        canvas.drawPath(topPath, flashPaint);
      }
      canvas.restore();
    }

    canvas.restore();
  }

  @override
  bool shouldRepaint(SortAnimationPainter oldDelegate) =>
      oldDelegate.progress != progress ||
      oldDelegate.timeline != timeline ||
      oldDelegate.geometry != geometry ||
      oldDelegate.cellPainter != cellPainter ||
      oldDelegate.colors != colors ||
      oldDelegate.symbols != symbols;
}

final class _PreparedFlyingTile {
  const _PreparedFlyingTile({
    required this.colorName,
    required this.center,
    required this.cellHeight,
    required this.flipScale,
    required this.polygon,
    required this.color,
    required this.thickness,
    required this.groundY,
    required this.altitude,
    required this.toLayer,
  });

  final String colorName;
  final Offset center;
  final double cellHeight;
  final double flipScale;
  final List<Offset> polygon;
  final Color color;
  final double thickness;
  final double groundY;
  final double altitude;
  final int toLayer;
}
