import 'dart:math' as math;
import 'dart:ui';

import '../../../adapters/presentation/hexa_merge/merge_presentation_models.dart';
import '../board/topology_layout.dart';

/// Turns a swipe into the direction ID closest to its angle (HM-01, T-35).
///
/// Computes each direction's screen angle from [layout] and the projected
/// [MergeDirectionSample] steps without depending on `GridTopology` or
/// `Coord`.
final class SwipeDirection {
  /// Builds direction angles from [samples] as drawn by [layout].
  ///
  /// Throws a [StateError] if [samples] is empty.
  factory SwipeDirection(
    TopologyLayout<String> layout,
    List<MergeDirectionSample> samples,
  ) {
    if (samples.isEmpty) {
      throw StateError('a board has at least one direction');
    }
    return SwipeDirection._([
      for (final sample in samples)
        (
          sample.id,
          _angleOf(
            layout.centerOf(sample.toKey) - layout.centerOf(sample.fromKey),
          ),
        ),
    ]);
  }

  SwipeDirection._(this._directions);

  final List<(String, double)> _directions;

  /// The direction ID closest to the angle of [swipe], or `null` if [swipe]
  /// has no length.
  String? of(Offset swipe) {
    if (swipe.distanceSquared == 0) return null;
    final angle = _angleOf(swipe);
    String? nearest;
    var smallest = double.infinity;
    for (final (directionId, directionAngle) in _directions) {
      final difference = _between(angle, directionAngle);
      if (difference < smallest) {
        smallest = difference;
        nearest = directionId;
      }
    }
    return nearest;
  }

  static double _angleOf(Offset vector) => math.atan2(vector.dy, vector.dx);

  static double _between(double a, double b) {
    final difference = (a - b).abs() % (2 * math.pi);
    return difference > math.pi ? 2 * math.pi - difference : difference;
  }
}
