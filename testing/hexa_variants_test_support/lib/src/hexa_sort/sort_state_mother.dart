import 'package:hexa_engine/hexa_engine.dart';
import 'package:hexa_topologies/hexa_topologies.dart';
import 'package:hexa_variants/hexa_variants.dart';

import 'color_stack_mother.dart';
import 'sort_level_mother.dart';

/// Valid Hexa Sort states for the tests, built in one place (D-176;
/// Khorikov, p. 45).
///
/// Every value has a default, so a test only names the data it is about:
/// the default level of [SortLevelMother] with its board, the stack `RRBG`
/// in the tray (the first of E-HS-GEN), the generator of the level's seed,
/// no goal met, score 0, no move and no stack placed yet.
abstract final class SortStateMother {
  /// A state of [level] (by default, [SortLevelMother.level]) with [stacks]
  /// added to its board.
  static SortState<HexCoord> state({
    SortLevel<HexCoord>? level,
    Map<HexCoord, ColorStack> stacks = const {},
    ColorStack? tray,
    Xorshift32? random,
    int goalsMet = 0,
    int score = 0,
    int moves = 0,
    int powersUsed = 0,
    Map<HexCoord, int>? wasps,
    Map<HexCoord, int>? covered,
    HexCoord? lastPlaced,
  }) {
    final played = level ?? SortLevelMother.level();
    return SortState(
      level: played,
      board: played.board.withCells(stacks),
      tray: tray ?? ColorStackMother.of('RRBG'),
      random: random ?? Xorshift32(played.seed),
      goalsMet: goalsMet,
      score: score,
      moves: moves,
      powersUsed: powersUsed,
      wasps: wasps,
      covered: covered,
      lastPlaced: lastPlaced,
    );
  }
}
