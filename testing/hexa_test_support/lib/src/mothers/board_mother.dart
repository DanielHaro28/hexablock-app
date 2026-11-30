import 'package:hexa_engine/hexa_engine.dart';

import '../engine/fake_cell.dart';
import '../engine/fake_coord.dart';
import '../engine/fake_topology.dart';

/// Valid boards of the engine's own cell shape for the tests, built in one
/// place (D-176; Khorikov, p. 45).
///
/// Every board is a rectangle of [FakeTopology] cells, named by column and
/// row from `(0, 0)`, the top left one. It is 3 cells wide and 1 high unless
/// a test says otherwise, so a test only names the size it is about.
abstract final class BoardMother {
  /// The cell shape of every board.
  static const topology = FakeTopology();

  /// The description of a [width] × [height] rectangle (D-90).
  static ShapeSpec spec({int width = 3, int height = 1}) =>
      ShapeSpec(FakeTopology.rectangle, [width, height]);

  /// A [width] × [height] rectangle with every cell empty.
  static Board<FakeCoord, FakeCell> empty({int width = 3, int height = 1}) =>
      Board.of(topology, spec(width: width, height: height));
}
