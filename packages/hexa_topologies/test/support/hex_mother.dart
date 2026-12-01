import 'package:hexa_engine/hexa_engine.dart';
import 'package:hexa_test_support/hexa_test_support.dart';
import 'package:hexa_topologies/hexa_topologies.dart';

/// Valid hexagonal boards and shapes for the tests of the topology, built in
/// one place (D-176; Khorikov, p. 45).
///
/// Every board is a hexagon of [HexTopology] cells around `(0, 0)`, in axial
/// coordinates (RN-HEX-01). It has radius [defaultRadius] unless a test
/// says otherwise; the tests name the radius whenever what they check
/// depends on it, and the cells they check by their coordinates, as the
/// examples of the rules do.
///
/// It lives in this package's `test/support/` because only the tests of the
/// topology use it (ESTRATEGIA-PRUEBAS §5.1); if another package needs it, it
/// moves to `testing/` (D-177).
abstract final class HexMother {
  /// The cell shape of every board.
  static const topology = HexTopology();

  /// The radius of a board unless a test says otherwise: 19 cells, the
  /// smaller of the two default boards of the rules (RN-TOP-10 to 12).
  static const defaultRadius = 2;

  /// The description of a hexagon of [radius] (D-90).
  static ShapeSpec spec({int radius = defaultRadius}) =>
      ShapeSpec(HexTopology.hexagon, [radius]);

  /// The cells of a hexagon of [radius].
  static Set<HexCoord> cells({int radius = defaultRadius}) =>
      topology.cellsOf(spec(radius: radius));

  /// A hexagon of [radius] with every cell empty.
  static HexBoard<FakeCell> board({int radius = defaultRadius}) =>
      HexBoard<FakeCell>.of(topology, spec(radius: radius));

  /// The arc of E-HEX-1: three cells with no symmetry, so it has six
  /// orientations.
  static Shape<HexCoord> arc() =>
      Shape.fromCells(const [HexCoord(0, 0), HexCoord(1, 0), HexCoord(1, 1)]);
}
