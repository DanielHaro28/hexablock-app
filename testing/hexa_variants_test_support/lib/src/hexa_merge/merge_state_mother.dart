import 'package:hexa_engine/hexa_engine.dart';
import 'package:hexa_test_support/hexa_test_support.dart';
import 'package:hexa_topologies/hexa_topologies.dart';
import 'package:hexa_variants/hexa_variants.dart';

/// Valid Hexa Merge states for the tests, built in one place (D-176;
/// Khorikov, p. 45).
///
/// Every value has a default, so a test only names the data it is about:
/// the board of RN-HM-10 for hexagons (radius 2, 19 cells), score 0 and
/// the generator of seed [seed]. The tiles are given by their values, cell
/// by cell, as the examples of 02-RN-HEXA-MERGE write them.
abstract final class MergeStateMother {
  /// The cell shape of every example of 02-RN-HEXA-MERGE.
  static const HexTopology topology = HexTopology();

  /// The board of RN-HM-10 for hexagons: radius 2, 19 cells.
  static final ShapeSpec board = ShapeSpec(HexTopology.hexagon, [2]);

  /// A 4 × 4 board of squares, to check that the rules work on another
  /// cell shape (RNF-04, D-25).
  static final ShapeSpec squares = ShapeSpec(FakeTopology.rectangle, [4, 4]);

  /// The seed of the states, unless a test gives its own generator.
  static const seed = 7;

  /// A state on the radius-2 board with [tiles], each cell with the value
  /// of its tile.
  static MergeState<HexCoord> state({
    Map<HexCoord, int> tiles = const {},
    int score = 0,
    Xorshift32? random,
    Set<HexCoord> stones = const {},
    Map<HexCoord, int> asleep = const {},
    HexCoord? flower,
    int powersUsed = 0,
  }) => _on(
    topology,
    board,
    tiles: tiles,
    score: score,
    random: random,
    stones: stones,
    asleep: asleep,
    flower: flower,
    powersUsed: powersUsed,
  );

  /// The modifiers of RN-HM-100 to 103: a stone from a 256 tile with a
  /// 10 % chance (2 at most), a tile asleep for 3 slides from a 128 tile
  /// with a 10 % chance, and the flower ×2 from 2 000 points. A test about
  /// one modifier gives a chance of 100 to make it appear, or a threshold
  /// out of reach to keep it away.
  static MergeModifiers modifiers({
    int stoneFromTile = 256,
    int maxStones = 2,
    int stoneChance = 10,
    int sleepFromTile = 128,
    int sleepChance = 10,
    int sleepSlides = 3,
    int flowerFromScore = 2000,
    int flowerMultiplier = 2,
  }) => MergeModifiers(
    stoneFromTile: stoneFromTile,
    maxStones: maxStones,
    stoneChance: stoneChance,
    sleepFromTile: sleepFromTile,
    sleepChance: sleepChance,
    sleepSlides: sleepSlides,
    flowerFromScore: flowerFromScore,
    flowerMultiplier: flowerMultiplier,
  );

  /// The row `r = 0` of E-HM-9: 2 on `(−2, 0)`, a stone on `(0, 0)` and 2
  /// on `(2, 0)`.
  static MergeState<HexCoord> exampleHm9() => state(
    tiles: {const HexCoord(-2, 0): 2, const HexCoord(2, 0): 2},
    stones: {const HexCoord(0, 0)},
  );

  /// The board of E-HM-10: the flower on `(2, 0)`, 4 on `(1, 0)` and 4 on
  /// `(2, 0)`.
  static MergeState<HexCoord> exampleHm10() => state(
    tiles: {const HexCoord(1, 0): 4, const HexCoord(2, 0): 4},
    flower: const HexCoord(2, 0),
  );

  /// The board of E-HM-8: 2 on `(0, 0)`, `(−1, 0)` and `(1, −1)`, 8 on
  /// `(1, 0)`, 16 on `(0, −1)` and 4 on `(0, 1)`, with 40 points.
  static MergeState<HexCoord> exampleHm8() => state(
    tiles: {
      const HexCoord(0, 0): 2,
      const HexCoord(-1, 0): 2,
      const HexCoord(1, -1): 2,
      const HexCoord(1, 0): 8,
      const HexCoord(0, -1): 16,
      const HexCoord(0, 1): 4,
    },
    score: 40,
  );

  /// A state on the 4 × 4 board of squares with [tiles].
  static MergeState<FakeCoord> onSquares({
    Map<FakeCoord, int> tiles = const {},
    int score = 0,
  }) => _on(const FakeTopology(), squares, tiles: tiles, score: score);

  /// The row `r = 0` with [values] from west to east, `null` for an empty
  /// cell (E-HM-2), every other cell empty and [score].
  static MergeState<HexCoord> row(List<int?> values, {int score = 0}) {
    assert(values.length == 5, 'the row r = 0 has 5 cells');
    return state(
      tiles: {
        for (final (index, value) in values.indexed)
          if (value != null) HexCoord(index - 2, 0): value,
      },
      score: score,
    );
  }

  /// The board "Antes" of E-HM-1: the row `r = 0` is `2 . 2 4 4`.
  static MergeState<HexCoord> exampleHm1() => row([2, null, 2, 4, 4]);

  /// The board "Después" of E-HM-1, the start of E-HM-7: 4 on `(1, 0)`, 8
  /// on `(2, 0)` and 12 points.
  static MergeState<HexCoord> exampleHm7() => state(
    tiles: {const HexCoord(1, 0): 4, const HexCoord(2, 0): 8},
    score: 12,
  );

  /// The board "Antes" of E-HM-3: on the line `s = 0`, 4 on `(2, −2)`, 2
  /// on `(0, 0)` and `(−1, 1)`, and 8 on `(−2, 2)`.
  static MergeState<HexCoord> exampleHm3() => state(
    tiles: {
      const HexCoord(2, -2): 4,
      const HexCoord(0, 0): 2,
      const HexCoord(-1, 1): 2,
      const HexCoord(-2, 2): 8,
    },
  );

  /// The board of E-HM-4: 2 on `(2, 0)`, 4 on `(1, 1)` and 8 on
  /// `(2, −1)`, each against the east border of its row.
  static MergeState<HexCoord> exampleHm4() => state(
    tiles: {
      const HexCoord(2, 0): 2,
      const HexCoord(1, 1): 4,
      const HexCoord(2, -1): 8,
    },
  );

  /// The full board of E-HM-5: `(q − r) mod 3` gives 0 → 2, 1 → 4 and
  /// 2 → 8, so no two neighbors are equal.
  static MergeState<HexCoord> exampleHm5() => state(
    tiles: {
      for (final cell in topology.cellsOf(board))
        cell: const [2, 4, 8][(cell.q - cell.r) % 3],
    },
  );

  /// The row `r = 0` with two 1024 against the east border: sliding east
  /// produces the 2048 of RN-HM-50.
  static MergeState<HexCoord> aboutToWin() =>
      row([null, null, null, 1024, 1024]);

  /// A full board where `(q − r) mod 3` gives 0 → 4, 1 → 2 and 2 → 8, so
  /// no two neighbors are equal, but the row `r = 0` is `8 4 2 1024 1024`.
  /// Sliding east fuses the 2048 of RN-HM-50 and leaves `. 8 4 2 2048`;
  /// the empty cell lies between an 8 and two 4, so the new 2 of the seed
  /// fills it with no equal neighbor and no slide is left after the victory
  /// (RN-HM-52, D-180).
  static MergeState<HexCoord> aboutToWinWithNoSlideLeft() => state(
    tiles: {
      for (final cell in topology.cellsOf(board))
        if (cell.r != 0) cell: const [4, 2, 8][(cell.q - cell.r) % 3],
      const HexCoord(-2, 0): 8,
      const HexCoord(-1, 0): 4,
      const HexCoord(0, 0): 2,
      const HexCoord(1, 0): 1024,
      const HexCoord(2, 0): 1024,
    },
  );

  /// The full board of [aboutToWinWithNoSlideLeft] with 512 where it has
  /// 1024: sliding east fuses a 1024, short of the target, and the new 2
  /// leaves no slide: the game is lost (RN-HM-52).
  static MergeState<HexCoord> oneSlideFromDefeatOnHexagons() => state(
    tiles: {
      for (final cell in topology.cellsOf(board))
        if (cell.r != 0) cell: const [4, 2, 8][(cell.q - cell.r) % 3],
      const HexCoord(-2, 0): 8,
      const HexCoord(-1, 0): 4,
      const HexCoord(0, 0): 2,
      const HexCoord(1, 0): 512,
      const HexCoord(2, 0): 512,
    },
  );

  /// A 2048 already on the board, whose victory was announced: the player
  /// kept playing (RN-HM-51).
  static MergeState<HexCoord> alreadyWon() =>
      state(tiles: {const HexCoord(2, 0): 2048, const HexCoord(-2, 0): 2});

  /// The 4 × 4 board of squares, full with 2 and 4 alternating like a
  /// chessboard, so no two neighbors are equal, except the top row, which
  /// is `4 2 4 .`. Sliding it east leaves `. 4 2 4`, and a new 2 on the
  /// corner fills the last cell: no slide is left (RN-HM-52).
  static MergeState<FakeCoord> oneSlideFromDefeat() => onSquares(
    tiles: {
      for (var y = 0; y < 4; y++)
        for (var x = 0; x < 4; x++)
          if (y > 0) FakeCoord(x, y): (x + y).isEven ? 2 : 4,
      const FakeCoord(0, 0): 4,
      const FakeCoord(1, 0): 2,
      const FakeCoord(2, 0): 4,
    },
  );

  /// The 4 × 4 board of squares of [oneSlideFromDefeat], but full and with
  /// the top row `4 4 2 4`: sliding it east fuses an 8 and leaves
  /// `. 8 2 4`, and a new 2 on the corner fills the last cell without
  /// equal neighbors (RN-HM-43).
  static MergeState<FakeCoord> oneSlideFromDefeatWithAnEight() => onSquares(
    tiles: {
      for (var y = 1; y < 4; y++)
        for (var x = 0; x < 4; x++) FakeCoord(x, y): (x + y).isEven ? 2 : 4,
      const FakeCoord(0, 0): 4,
      const FakeCoord(1, 0): 4,
      const FakeCoord(2, 0): 2,
      const FakeCoord(3, 0): 4,
    },
  );

  static MergeState<C> _on<C extends Coord>(
    GridTopology<C> topology,
    ShapeSpec shape, {
    required Map<C, int> tiles,
    required int score,
    Xorshift32? random,
    Set<C> stones = const {},
    Map<C, int> asleep = const {},
    C? flower,
    int powersUsed = 0,
  }) => MergeState(
    board: Board<C, Tile>.of(topology, shape).withCells({
      for (final MapEntry(:key, :value) in tiles.entries) key: Tile(value),
    }),
    random: random ?? Xorshift32(seed),
    seed: seed,
    score: score,
    stones: stones,
    asleep: asleep,
    flower: flower,
    powersUsed: powersUsed,
  );
}
