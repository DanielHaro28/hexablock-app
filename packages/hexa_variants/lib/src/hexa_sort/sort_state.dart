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
/// RN-COM-45). It also keeps the cell of the last placed stack, where the
/// cascade starts (RN-HS-42, D-189), and how many stacks were placed: the
/// moves of the attempt (RN-HS-61, 71). Hexa Sort has no undo, so the count
/// lives in the state as D-109 says.
final class SortState<C extends Coord>
    implements GameState<C, ColorStack>, IRandomSeeded, ILevelBased {
  /// A state of [level] with [board], the stack the [tray] offers, the
  /// generator [random] after drawing it, [goalsMet] goals, [score],
  /// [moves] placed stacks and the cell of the last placed stack,
  /// [lastPlaced] (`null` before the first one).
  ///
  /// Throws an [ArgumentError] if [goalsMet], [score] or [moves] is
  /// negative.
  SortState({
    required this.level,
    required this.board,
    required this.tray,
    required this.random,
    this.goalsMet = 0,
    this.score = 0,
    this.moves = 0,
    this.lastPlaced,
  }) {
    if (goalsMet < 0) {
      throw ArgumentError.value(goalsMet, 'goalsMet', 'must not be negative');
    }
    if (score < 0) {
      throw ArgumentError.value(score, 'score', 'must not be negative');
    }
    if (moves < 0) {
      throw ArgumentError.value(moves, 'moves', 'must not be negative');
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

  /// How many stacks were placed: the moves of the attempt (RN-HS-61, 71).
  final int moves;

  /// The cell where the last stack was placed, or `null` if none was
  /// placed yet: the first cell of the cascade (RN-HS-42, D-189).
  final C? lastPlaced;

  /// How many goals win the level (RN-HS-52).
  int get goals => level.goals;

  @override
  int get seed => level.seed;

  @override
  String get levelId => level.id;

  /// A copy of this state with the given fields changed. The level never
  /// changes during a game (D-165). [lastPlaced] cannot go back to `null`:
  /// a saved game is restored with the constructor (D-189).
  SortState<C> copyWith({
    Board<C, ColorStack>? board,
    ColorStack? tray,
    Xorshift32? random,
    int? goalsMet,
    int? score,
    int? moves,
    C? lastPlaced,
  }) => SortState(
    level: level,
    board: board ?? this.board,
    tray: tray ?? this.tray,
    random: random ?? this.random,
    goalsMet: goalsMet ?? this.goalsMet,
    score: score ?? this.score,
    moves: moves ?? this.moves,
    lastPlaced: lastPlaced ?? this.lastPlaced,
  );

  @override
  bool operator ==(Object other) =>
      other is SortState<C> &&
      other.level == level &&
      other.board == board &&
      other.tray == tray &&
      other.random == random &&
      other.goalsMet == goalsMet &&
      other.score == score &&
      other.moves == moves &&
      other.lastPlaced == lastPlaced;

  @override
  int get hashCode => Object.hash(
    level,
    board,
    tray,
    random,
    goalsMet,
    score,
    moves,
    lastPlaced,
  );

  @override
  String toString() =>
      'SortState(${level.id}, goals: $goalsMet/$goals, score: $score, '
      'moves: $moves, tray: $tray, last placed: $lastPlaced, $board)';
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

/// What a Hexa Sort turn did, for the screen, the sound and the analytics,
/// in the order of RN-HS §11 (RN-COM-25).
sealed class SortEvent<C extends Coord> extends GameEvent<C> {
  const SortEvent();
}

/// The stack of the tray, [stack], now stands on [cell] (RN-HS-30).
final class StackPlaced<C extends Coord> extends SortEvent<C> {
  /// [stack] was placed on [cell].
  const StackPlaced(this.cell, this.stack);

  /// Where the stack went.
  final C cell;

  /// The stack that was placed.
  final ColorStack stack;

  @override
  bool operator ==(Object other) =>
      other is StackPlaced<C> && other.cell == cell && other.stack == stack;

  @override
  int get hashCode => Object.hash(cell, stack);

  @override
  String toString() => 'StackPlaced($cell, $stack)';
}

/// The tray offers a new [stack], drawn after the last one was placed
/// (RN-HS-20, 21).
final class StackOffered<C extends Coord> extends SortEvent<C> {
  /// The tray now offers [stack].
  const StackOffered(this.stack);

  /// The new stack of the tray.
  final ColorStack stack;

  @override
  bool operator ==(Object other) =>
      other is StackOffered<C> && other.stack == stack;

  @override
  int get hashCode => Object.hash(StackOffered, stack);

  @override
  String toString() => 'StackOffered($stack)';
}

/// The top block of the stack on [origin], [count] tiles of [color], moved
/// onto the stack on [destination] (RN-HS-40). One event per transfer, in
/// the order of the cascade (RN-HS-45).
final class StackTransferred<C extends Coord> extends SortEvent<C> {
  /// [count] tiles of [color] went from [origin] to [destination].
  const StackTransferred(this.origin, this.destination, this.color, this.count);

  /// The cell the block left.
  final C origin;

  /// The cell the block went to.
  final C destination;

  /// The color of the block.
  final TileColor color;

  /// How many tiles the block had.
  final int count;

  @override
  bool operator ==(Object other) =>
      other is StackTransferred<C> &&
      other.origin == origin &&
      other.destination == destination &&
      other.color == color &&
      other.count == count;

  @override
  int get hashCode => Object.hash(origin, destination, color, count);

  @override
  String toString() =>
      'StackTransferred($origin -> $destination, $count x $color)';
}

/// The top block of the stack on [cell], [count] tiles of [color], reached
/// 10 or more tiles after a transfer and left the board: one goal met
/// (RN-HS-50). It comes right after that transfer, in the order of the
/// cascade (RN-HS-45).
final class GoalCompleted<C extends Coord> extends SortEvent<C> {
  /// The block of [count] tiles of [color] on [cell] met a goal.
  const GoalCompleted(this.cell, this.color, this.count);

  /// The cell whose top block left the board.
  final C cell;

  /// The color of the block.
  final TileColor color;

  /// How many tiles the block had: 10 or more (RN-HS-50).
  final int count;

  @override
  bool operator ==(Object other) =>
      other is GoalCompleted<C> &&
      other.cell == cell &&
      other.color == color &&
      other.count == count;

  @override
  int get hashCode => Object.hash(GoalCompleted, cell, color, count);

  @override
  String toString() => 'GoalCompleted($cell, $count x $color)';
}
