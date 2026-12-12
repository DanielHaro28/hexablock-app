import 'package:hexa_engine/hexa_engine.dart';
import 'package:hexa_test_support/hexa_test_support.dart';
import 'package:hexa_topologies/hexa_topologies.dart';
import 'package:hexa_variants/hexa_variants.dart';

import 'lines_piece_mother.dart';

/// Valid Hexa Lines states for the tests, built in one place (D-176;
/// Khorikov, p. 45).
///
/// Every value has a default, so a test only names the data it is about:
/// the board of RN-HL-10 for hexagons, a tray of three monos, score and
/// streak 0, and the generator of seed [seed]. The occupied cells are
/// filled with [filling], a color no piece of the catalog has.
abstract final class LinesStateMother {
  /// The board of RN-HL-10 for hexagons: radius 4, 61 cells.
  static final ShapeSpec board = ShapeSpec(HexTopology.hexagon, [4]);

  /// The board on [LinesPieceMother.twoCellTypes]: 4 × 4 cells.
  static final ShapeSpec twoCellTypesBoard = ShapeSpec(FakeTopology.rectangle, [
    4,
    4,
  ]);

  /// How many cells [board] has (61, RN-HL-10).
  static final int boardCells = LinesPieceMother.topology.cellsOf(board).length;

  /// The color of the cells a state starts with occupied.
  static const filling = PieceColor('grey');

  /// The seed of the states, unless a test gives its own generator.
  static const seed = 7;

  /// A state on the radius-4 board with [occupied] cells.
  static LinesState<HexCoord> state({
    Iterable<HexCoord> occupied = const [],
    List<LinesPiece<HexCoord>?>? tray,
    int score = 0,
    int streak = 0,
    Xorshift32? random,
  }) => _on(
    LinesPieceMother.topology,
    board,
    occupied: occupied,
    tray:
        tray ??
        [
          LinesPieceMother.mono(),
          LinesPieceMother.mono(),
          LinesPieceMother.mono(),
        ],
    score: score,
    streak: streak,
    random: random,
  );

  /// A saved tray with a drop still ready to play (RN-POD-16).
  static LinesState<HexCoord> withDrop() {
    final base = state();
    final mono = LinesPieceMother.mono();
    return base.copyWith(
      powersUsed: 1,
      tray: [
        ...base.tray,
        LinesPiece.drop(CellShape(mono.shape.cells.single), mono.color),
      ],
    );
  }

  /// A state on the radius-4 board with every cell occupied but [empty].
  static LinesState<HexCoord> fullBut(
    Set<HexCoord> empty, {
    List<LinesPiece<HexCoord>?>? tray,
  }) => state(
    occupied: [
      for (final cell in LinesPieceMother.topology.cellsOf(board))
        if (!empty.contains(cell)) cell,
    ],
    tray: tray,
  );

  /// The board of E-HL-1, also the initial state of E-HL-3: `(0, −4)`,
  /// `(1, −4)` and `(2, −4)` occupied.
  static LinesState<HexCoord> exampleHl1({
    List<LinesPiece<HexCoord>?>? tray,
    int streak = 0,
  }) => state(
    occupied: const [HexCoord(0, -4), HexCoord(1, -4), HexCoord(2, -4)],
    tray: tray,
    streak: streak,
  );

  /// The cells occupied in E-HL-2: `(0, −4)…(3, −4)` and `(4, −3)…(4, 0)`.
  static const List<HexCoord> exampleHl2Cells = [
    HexCoord(0, -4), HexCoord(1, -4), HexCoord(2, -4), HexCoord(3, -4), //
    HexCoord(4, -3), HexCoord(4, -2), HexCoord(4, -1), HexCoord(4, 0),
  ];

  /// The board of E-HL-2: two lines that a mono on `(4, −4)` completes.
  static LinesState<HexCoord> exampleHl2({
    List<LinesPiece<HexCoord>?>? tray,
    int streak = 0,
  }) => state(occupied: exampleHl2Cells, tray: tray, streak: streak);

  /// The 9 empty cells of E-HL-4: no two are neighbours and no line is
  /// complete.
  static final Set<HexCoord> exampleHl4Empty = Set.unmodifiable({
    const HexCoord(4, -4),
    const HexCoord(-1, -3),
    const HexCoord(1, -2),
    const HexCoord(3, -1),
    const HexCoord(-2, 0),
    const HexCoord(-4, 1),
    const HexCoord(2, 2),
    const HexCoord(0, 3),
    const HexCoord(-3, 4),
  });

  /// The cell whose mono leaves the board of E-HL-4.
  static const exampleHl4LastCell = HexCoord(0, 0);

  /// The board of E-HL-4 with [exampleHl4LastCell] still empty: a mono of
  /// [tray] played there leaves the board of the example.
  static LinesState<HexCoord> beforeExampleHl4({
    List<LinesPiece<HexCoord>?>? tray,
  }) => fullBut({...exampleHl4Empty, exampleHl4LastCell}, tray: tray);

  /// A state on the 4 × 4 board of [LinesPieceMother.twoCellTypes] with
  /// [occupied] cells.
  static LinesState<FakeCoord> onTwoCellTypes({
    required List<LinesPiece<FakeCoord>?> tray,
    Iterable<FakeCoord> occupied = const [],
  }) => _on(
    LinesPieceMother.twoCellTypes,
    twoCellTypesBoard,
    occupied: occupied,
    tray: tray,
  );

  static LinesState<C> _on<C extends Coord>(
    GridTopology<C> topology,
    ShapeSpec board, {
    required Iterable<C> occupied,
    required List<LinesPiece<C>?> tray,
    int score = 0,
    int streak = 0,
    Xorshift32? random,
  }) => LinesState(
    board: Board<C, PieceColor>.of(
      topology,
      board,
    ).withCells({for (final cell in occupied) cell: filling}),
    tray: tray,
    random: random ?? Xorshift32(seed),
    seed: seed,
    score: score,
    streak: streak,
  );
}
