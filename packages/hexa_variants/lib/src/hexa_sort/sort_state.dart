import 'package:hexa_engine/hexa_engine.dart';

import 'color_stack.dart';
import 'sort_level.dart';
import 'sort_move.dart';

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
  /// negative, or if [powersUsed] is negative.
  SortState({
    required this.level,
    required this.board,
    required this.tray,
    required this.random,
    this.goalsMet = 0,
    this.score = 0,
    this.moves = 0,
    this.lastPlaced,
    this.powersUsed = 0,
    this.turnMove,
    Map<C, int>? wasps,
    Map<C, int>? covered,
  }) : wasps = wasps == null ? level.wasps : Map.unmodifiable(wasps),
       covered = covered == null ? level.covered : Map.unmodifiable(covered) {
    _checkCountdowns(this.wasps, level.wasps, occupied: true);
    _checkCountdowns(this.covered, level.covered, occupied: false);
    if (goalsMet < 0) {
      throw ArgumentError.value(goalsMet, 'goalsMet', 'must not be negative');
    }
    if (score < 0) {
      throw ArgumentError.value(score, 'score', 'must not be negative');
    }
    if (moves < 0) {
      throw ArgumentError.value(moves, 'moves', 'must not be negative');
    }
    if (powersUsed < 0) {
      throw ArgumentError.value(
        powersUsed,
        'powersUsed',
        'must not be negative',
      );
    }
  }

  void _checkCountdowns(
    Map<C, int> countdowns,
    Map<C, int> initial, {
    required bool occupied,
  }) {
    for (final MapEntry(key: cell, :value) in countdowns.entries) {
      final max = initial[cell];
      if (max == null ||
          value < 1 ||
          value > max ||
          !board.contains(cell) ||
          (board.cell(cell) != null) != occupied) {
        throw ArgumentError('Invalid Sort modifier in the current state');
      }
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

  /// Total accepted powers in this game (RN-POD-16).
  final int powersUsed;

  /// The placement or exchange currently being resolved. Turn steps clear
  /// this before returning a settled state, so saved games only keep history.
  final SortMove<C>? turnMove;

  /// Remaining neighboring goals per active wasp.
  final Map<C, int> wasps;

  /// Remaining neighboring goals per covered comb.
  final Map<C, int> covered;

  /// How many goals win the level (RN-HS-52).
  int get goals => level.goals;

  @override
  int get seed => level.seed;

  @override
  String get levelId => level.id;

  /// A copy of this state with the given fields changed. The level never
  /// changes during a game (D-165). [lastPlaced] cannot go back to `null`:
  /// a saved game is restored with the constructor (D-189). The in-flight
  /// [turnMove] is carried only when a turn step supplies it.
  SortState<C> copyWith({
    Board<C, ColorStack>? board,
    ColorStack? tray,
    Xorshift32? random,
    int? goalsMet,
    int? score,
    int? moves,
    C? lastPlaced,
    int? powersUsed,
    SortMove<C>? turnMove,
    Map<C, int>? wasps,
    Map<C, int>? covered,
  }) => SortState(
    level: level,
    board: board ?? this.board,
    tray: tray ?? this.tray,
    random: random ?? this.random,
    goalsMet: goalsMet ?? this.goalsMet,
    score: score ?? this.score,
    moves: moves ?? this.moves,
    lastPlaced: lastPlaced ?? this.lastPlaced,
    powersUsed: powersUsed ?? this.powersUsed,
    turnMove: turnMove,
    wasps: wasps ?? this.wasps,
    covered: covered ?? this.covered,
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
      other.lastPlaced == lastPlaced &&
      other.powersUsed == powersUsed &&
      other.turnMove == turnMove &&
      sameSortCountdowns(wasps, other.wasps) &&
      sameSortCountdowns(covered, other.covered);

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
    powersUsed,
    turnMove,
    sortCountdownHash(wasps),
    sortCountdownHash(covered),
  );

  @override
  String toString() =>
      'SortState(${level.id}, goals: $goalsMet/$goals, score: $score, '
      'moves: $moves, powers: $powersUsed, tray: $tray, last placed: $lastPlaced, $board)';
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

/// «Otra pila» threw away the stack of the tray (RN-HS-91), so the screen
/// can tell it from the offer that follows every placement (RN-POD-42).
final class StackDiscarded<C extends Coord> extends SortEvent<C> {
  /// The stack was thrown away.
  const StackDiscarded();

  @override
  bool operator ==(Object other) => other is StackDiscarded<C>;

  @override
  int get hashCode => (StackDiscarded).hashCode;

  @override
  String toString() => 'StackDiscarded()';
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

/// The hammer removed a whole stack (RN-HS-91).
final class StackRemoved<C extends Coord> extends SortEvent<C> {
  const StackRemoved(this.cell);

  final C cell;

  @override
  bool operator ==(Object other) =>
      other is StackRemoved<C> && other.cell == cell;

  @override
  int get hashCode => Object.hash(StackRemoved, cell);
}

/// Two stacks traded places before the cascade (RN-HS-92).
final class StacksSwapped<C extends Coord> extends SortEvent<C> {
  const StacksSwapped(this.first, this.second);

  final C first;
  final C second;

  @override
  bool operator ==(Object other) =>
      other is StacksSwapped<C> &&
      other.first == first &&
      other.second == second;

  @override
  int get hashCode => Object.hash(StacksSwapped, first, second);
}

/// Sort's two modifiers that count down when a neighboring goal is met.
enum SortCountdownKind { wasp, coveredComb }

/// A goal changed the number of goals remaining on a neighboring cell.
final class SortCountdownChanged<C extends Coord> extends SortEvent<C> {
  const SortCountdownChanged(this.cell, this.kind, this.remaining);

  final C cell;
  final SortCountdownKind kind;

  /// Zero means the wasp left or the comb opened.
  final int remaining;

  @override
  bool operator ==(Object other) =>
      other is SortCountdownChanged<C> &&
      other.cell == cell &&
      other.kind == kind &&
      other.remaining == remaining;

  @override
  int get hashCode => Object.hash(SortCountdownChanged, cell, kind, remaining);
}
