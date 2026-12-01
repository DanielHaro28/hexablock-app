import 'package:hexa_engine/hexa_engine.dart';

import '../engine/fake_coord.dart';

/// Valid shapes of the engine's own cell shape for the tests, built in one
/// place (D-176; Khorikov, p. 45).
///
/// A shape is normalized (its first cell in reading order is `(0, 0)`)
/// unless the test moves it by [dx] columns and [dy] rows, to check what
/// happens to a shape that is not.
abstract final class ShapeMother {
  /// The L of three cells, `(0, 0)`, `(0, 1)` and `(1, 1)`: four different
  /// orientations under a quarter turn.
  static Shape<FakeCoord> ell({int dx = 0, int dy = 0}) => _at(
    const [FakeCoord(0, 0), FakeCoord(0, 1), FakeCoord(1, 1)],
    dx: dx,
    dy: dy,
  );

  /// Two cells side by side, `(0, 0)` and `(1, 0)`, or one above the other,
  /// `(0, 0)` and `(0, 1)`, if [upright]: two orientations under a quarter
  /// turn.
  static Shape<FakeCoord> domino({
    bool upright = false,
    int dx = 0,
    int dy = 0,
  }) => _at(
    [
      const FakeCoord(0, 0),
      if (upright) const FakeCoord(0, 1) else const FakeCoord(1, 0),
    ],
    dx: dx,
    dy: dy,
  );

  /// A 2 × 2 block: it looks the same after every rotation.
  static Shape<FakeCoord> block() => Shape.fromCells(const [
    FakeCoord(0, 0),
    FakeCoord(1, 0),
    FakeCoord(0, 1),
    FakeCoord(1, 1),
  ]);

  /// The cells `(0, 0)`, `(1, 0)` and `(0, 1)` built from two parts (D-35):
  /// a [domino] and the single cell under its first one.
  static CompositeShape<FakeCoord> composite() =>
      CompositeShape([domino(), const CellShape(FakeCoord(0, 1))]);

  static Shape<FakeCoord> _at(
    List<FakeCoord> cells, {
    required int dx,
    required int dy,
  }) => Shape.fromCells([for (final c in cells) FakeCoord(c.x + dx, c.y + dy)]);
}
