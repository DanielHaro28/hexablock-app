import 'dart:math' as math;
import 'dart:ui';

import 'package:hexa_engine/hexa_engine.dart';

import '../board/topology_layout.dart';

/// Turns a swipe into the direction of the topology closest to its angle
/// (HM-01: "the gesture is read as the nearest direction").
///
/// Each direction is drawn as the step from the central cell of the board
/// to its neighbor in that direction: it only asks the topology for the
/// step and the layout for where the two cells are drawn, so it holds no
/// geometry of its own. On hexagons and squares every cell sees its
/// neighbors at the same angles. On a cell shape where they depend on the
/// cell, the angles are those of the central cell; whether that is enough
/// is decided with that topology. It holds no rule of the game: whether the
/// slide changes the board is for the use case (RN-HM-31).
final class SwipeDirection<C extends Coord> {
  /// The directions of [topology] as [layout] draws them around the
  /// central cell of [cells], the cells of the board.
  ///
  /// Throws a [StateError] if [cells] is empty.
  factory SwipeDirection(
    GridTopology<C> topology,
    TopologyLayout<C> layout,
    Iterable<C> cells,
  ) {
    final from = _centralCell(layout, cells);
    return SwipeDirection._([
      for (final direction in topology.directions)
        (
          direction,
          _angleOf(
            layout.centerOf(topology.step(from, direction)) -
                layout.centerOf(from),
          ),
        ),
    ]);
  }

  SwipeDirection._(this._directions);

  final List<(Direction, double)> _directions;

  /// The direction closest to the angle of [swipe], or `null` if the swipe
  /// has no length.
  Direction? of(Offset swipe) {
    if (swipe.distanceSquared == 0) return null;
    final angle = _angleOf(swipe);
    Direction? nearest;
    var smallest = double.infinity;
    for (final (direction, directionAngle) in _directions) {
      final difference = _between(angle, directionAngle);
      if (difference < smallest) {
        smallest = difference;
        nearest = direction;
      }
    }
    return nearest;
  }

  /// The cell of [cells] drawn nearest to the middle of them all.
  static C _centralCell<C extends Coord>(
    TopologyLayout<C> layout,
    Iterable<C> cells,
  ) {
    if (cells.isEmpty) throw StateError('a board has at least one cell');
    final centers = {for (final cell in cells) cell: layout.centerOf(cell)};
    final middle =
        centers.values.reduce((a, b) => a + b) / centers.length.toDouble();
    return centers.entries
        .reduce(
          (a, b) =>
              (a.value - middle).distanceSquared <=
                  (b.value - middle).distanceSquared
              ? a
              : b,
        )
        .key;
  }

  static double _angleOf(Offset vector) => math.atan2(vector.dy, vector.dx);

  /// The smaller angle between [a] and [b], from 0 to pi.
  static double _between(double a, double b) {
    final difference = (a - b).abs() % (2 * math.pi);
    return difference > math.pi ? 2 * math.pi - difference : difference;
  }
}
