import 'package:hexa_engine/hexa_engine.dart';

import 'color_stack.dart';
import 'sort_level.dart';

/// The state of a Hexa Sort game (ARQ-02 §4.2): immutable, so a turn returns
/// a new one.
///
/// It keeps the [level] it is played on, with its goals, palette and stack
/// parameters, so a saved game goes on with that version even if the
/// server updates the level (D-165, RN-COM-115). The generator is part of
/// the state (RN-COM-42); the game's seed is the level's (RN-HS-21,
/// RN-COM-45).
final class SortState<C extends Coord>
    implements GameState<C, ColorStack>, IRandomSeeded, ILevelBased {
  /// A state of [level] with [board], the stack the [tray] offers, the
  /// generator [random] after drawing it, [goalsMet] goals and [score].
  ///
  /// Throws an [ArgumentError] if [goalsMet] or [score] is negative.
  SortState({
    required this.level,
    required this.board,
    required this.tray,
    required this.random,
    this.goalsMet = 0,
    this.score = 0,
  }) {
    if (goalsMet < 0) {
      throw ArgumentError.value(goalsMet, 'goalsMet', 'must not be negative');
    }
    if (score < 0) {
      throw ArgumentError.value(score, 'score', 'must not be negative');
    }
  }

  /// The level being played, as it was when the game started (D-165).
  final SortLevel<C> level;

  @override
  final Board<C, ColorStack> board;

  /// The stack the tray offers: one at a time (RN-HS-20).
  final ColorStack tray;

  /// The game's generator, after the last draw.
  final Xorshift32 random;

  /// How many goals were met (RN-HS-50).
  final int goalsMet;

  @override
  final int score;

  /// How many goals win the level (RN-HS-52).
  int get goals => level.goals;

  @override
  int get seed => level.seed;

  @override
  String get levelId => level.id;

  @override
  bool operator ==(Object other) =>
      other is SortState<C> &&
      other.level == level &&
      other.board == board &&
      other.tray == tray &&
      other.random == random &&
      other.goalsMet == goalsMet &&
      other.score == score;

  @override
  int get hashCode => Object.hash(level, board, tray, random, goalsMet, score);

  @override
  String toString() =>
      'SortState(${level.id}, goals: $goalsMet/$goals, score: $score, '
      'tray: $tray, $board)';
}

/// The only Hexa Sort move: put the stack of the tray on [cell]
/// (RN-HS-30).
final class PlaceStack<C extends Coord> {
  /// A move that places the tray's stack on [cell].
  const PlaceStack(this.cell);

  /// Where the stack goes.
  final C cell;

  @override
  bool operator ==(Object other) =>
      other is PlaceStack<C> && other.cell == cell;

  @override
  int get hashCode => cell.hashCode;

  @override
  String toString() => 'PlaceStack($cell)';
}
