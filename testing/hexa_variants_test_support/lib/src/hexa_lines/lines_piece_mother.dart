import 'package:hexa_engine/hexa_engine.dart';
import 'package:hexa_test_support/hexa_test_support.dart';
import 'package:hexa_topologies/hexa_topologies.dart';
import 'package:hexa_variants/hexa_variants.dart';

/// Valid Hexa Lines pieces for the tests, built in one place (D-176;
/// Khorikov, p. 45): the catalog for hexagons (RN-HL-23), written the way
/// the configuration gives it, and the pieces of its table.
///
/// Each family of [catalog] has only its base shape (the first orientation
/// of the table); the source derives the rest with the topology. The colors
/// are test data: RN-HL-01 makes them visual only and the rules do not fix
/// them.
abstract final class LinesPieceMother {
  /// The topology of every example of 02-RN-HEXA-LINES, which gives the
  /// orientations of each piece.
  static const topology = HexTopology();

  /// A topology with two cell types (like triangles ▲ and ▼), to show that
  /// the variant assumes no cell shape (RNF-04, D-25).
  static const twoCellTypes = FakeCheckeredTopology();

  /// A shape of hexagons, from their `(q, r)`.
  static Shape<HexCoord> shapeOf(List<(int, int)> cells) =>
      Shape.fromCells([for (final (q, r) in cells) HexCoord(q, r)]);

  /// The 8 families of RN-HL-23, in the order of the table.
  static final List<LinesFamily<HexCoord>> catalog = List.unmodifiable([
    _family([(0, 0)], 5, 'red'), // 1 mono
    _family([(0, 0), (1, 0)], 10, 'orange'), // 2 domino
    _family([(0, 0), (1, 0), (2, 0)], 15, 'yellow'), // 3 line of 3
    _family([(0, 0), (1, 0), (1, 1)], 15, 'green'), // 4 arc of 3
    _family([(0, 0), (1, 0), (0, 1)], 15, 'teal'), // 5 triangle of 3
    _family([(0, 0), (1, 0), (2, 0), (3, 0)], 15, 'blue'), // 6 line of 4
    _family([(0, 0), (1, 0), (0, 1), (1, 1)], 15, 'purple'), // 7 rhombus
    _family([(0, 0), (1, 0), (2, 0), (3, 0), (4, 0)], 10, 'pink'), // 8 line 5
  ]);

  static LinesFamily<HexCoord> _family(
    List<(int, int)> base,
    int weight,
    String color,
  ) => LinesFamily(
    shape: shapeOf(base),
    weight: weight,
    color: PieceColor(color),
  );

  /// Every orientation of RN-HL-23, family by family, as the table lists
  /// them.
  static const List<List<List<(int, int)>>> orientationTable = [
    [
      [(0, 0)],
    ],
    [
      [(0, 0), (1, 0)],
      [(0, 0), (0, 1)],
      [(0, 0), (-1, 1)],
    ],
    [
      [(0, 0), (1, 0), (2, 0)],
      [(0, 0), (0, 1), (0, 2)],
      [(0, 0), (-1, 1), (-2, 2)],
    ],
    [
      [(0, 0), (1, 0), (1, 1)],
      [(0, 0), (0, 1), (-1, 2)],
      [(0, 0), (-2, 1), (-1, 1)],
      [(0, 0), (0, 1), (1, 1)],
      [(0, 0), (-1, 1), (-1, 2)],
      [(0, 0), (1, 0), (-1, 1)],
    ],
    [
      [(0, 0), (1, 0), (0, 1)],
      [(0, 0), (-1, 1), (0, 1)],
    ],
    [
      [(0, 0), (1, 0), (2, 0), (3, 0)],
      [(0, 0), (0, 1), (0, 2), (0, 3)],
      [(0, 0), (-1, 1), (-2, 2), (-3, 3)],
    ],
    [
      [(0, 0), (1, 0), (0, 1), (1, 1)],
      [(0, 0), (-1, 1), (0, 1), (-1, 2)],
      [(0, 0), (1, 0), (-1, 1), (0, 1)],
    ],
    [
      [(0, 0), (1, 0), (2, 0), (3, 0), (4, 0)],
      [(0, 0), (0, 1), (0, 2), (0, 3), (0, 4)],
      [(0, 0), (-1, 1), (-2, 2), (-3, 3), (-4, 4)],
    ],
  ];

  /// Orientation [orientation] of family [family] (both from 0) of
  /// RN-HL-23, with the family's color.
  static LinesPiece<HexCoord> table(int family, int orientation) => LinesPiece(
    shapeOf(orientationTable[family][orientation]),
    catalog[family].color,
  );

  /// The piece of one cell (family 1).
  static LinesPiece<HexCoord> mono() => table(0, 0);

  /// The domino `(0, 0)(1, 0)` (family 2, first orientation).
  static LinesPiece<HexCoord> domino() => table(1, 0);

  /// The line of 3 `(0, 0)(1, 0)(2, 0)` (family 3, first orientation).
  static LinesPiece<HexCoord> lineOf3() => table(2, 0);

  /// The triangle of 3 `(0, 0)(1, 0)(0, 1)` (family 5, first orientation).
  static LinesPiece<HexCoord> triangle() => table(4, 0);

  /// A piece of [cells], on any cell shape, with [color].
  static LinesPiece<C> of<C extends Coord>(
    List<C> cells, {
    PieceColor color = const PieceColor('red'),
  }) => LinesPiece(Shape.fromCells(cells), color);

  /// The piece source of [catalog] on hexagons (RN-HL-23, 24), as the
  /// factory builds it.
  static LinesPieceSource<HexCoord> source() =>
      LinesPieceSource(topology, catalog);

  /// The piece of one cell on [twoCellTypes].
  static LinesPiece<FakeCoord> twoCellTypesMono() =>
      of(const [FakeCoord(0, 0)]);

  /// The domino on [twoCellTypes].
  static LinesPiece<FakeCoord> twoCellTypesDomino() =>
      of(const [FakeCoord(0, 0), FakeCoord(1, 0)]);

  /// The catalog on [twoCellTypes]: the mono and the domino, half and half.
  static final List<LinesFamily<FakeCoord>> twoCellTypesCatalog =
      List.unmodifiable([
        for (final piece in [twoCellTypesMono(), twoCellTypesDomino()])
          LinesFamily(shape: piece.shape, weight: 50, color: piece.color),
      ]);
}
