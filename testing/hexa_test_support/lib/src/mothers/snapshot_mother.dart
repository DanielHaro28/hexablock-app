import 'package:hexa_engine/hexa_engine.dart';

import '../engine/fake_cell.dart';
import '../engine/fake_coord.dart';
import '../engine/fake_rules.dart';
import '../engine/fake_seeded.dart';
import 'board_mother.dart';

/// Valid states of a game played along a row, and the saved games that
/// continue it with its undo history (D-107), built in one place for the
/// tests (D-176; Khorikov, p. 45).
///
/// The game is a row of [defaultCells] empty cells unless a test says
/// otherwise: room for a few moves before the board is full. Its moves put a
/// piece on the cells in order, from the first one, as [FakeRules] play
/// them. The game with chance draws each piece with a generator seeded with
/// [seed], as [rulesWithChance] play it (RN-COM-61). A saved game keeps the
/// very states of the moves it played, so a test can tell which one the
/// history restores, and it never ends with its last move: it is a game to
/// continue.
abstract final class SnapshotMother {
  /// The cells of the row unless a test says otherwise.
  static const defaultCells = 6;

  /// The seed of every game with chance (E-COM-1).
  static const seed = 12345;

  /// The rules of every game with chance: each piece is drawn from three
  /// with the generator of the state (RN-COM-61).
  static const rulesWithChance = FakeSeededRules(
    labels: ['red', 'green', 'blue'],
  );

  /// A game on a row of [cells] before its first move.
  static FakeState start({int cells = defaultCells}) =>
      FakeState(BoardMother.empty(width: cells));

  /// A game with chance on a row of [cells] before its first move: its
  /// generator is the one of [seed].
  static FakeSeededState startWithChance({int cells = defaultCells}) =>
      FakeSeededState.start(BoardMother.empty(width: cells), seed: seed);

  /// A game saved after [played] moves on a row of [cells], of which the
  /// last [undone] were undone (D-107), with the [activeTime] it was played
  /// for if it measures time (D-113).
  ///
  /// It continues at the state after move `played - undone`, with the states
  /// before it to undo and the ones after it to redo, oldest first.
  static SavedGame<FakeState> savedGame({
    int played = 3,
    int undone = 0,
    int cells = defaultCells,
    Duration? activeTime,
  }) => _saved(
    _movesOf(FakeRules(), start(cells: cells), played),
    undone,
    activeTime: activeTime,
  );

  /// A saved one-cell game that is waiting for a rescue power.
  static SavedGame<FakeState> savedGameInRescue() => SavedGame(
    FakeState(
      BoardMother.empty(width: 1)
          .withCells({const FakeCoord(0, 0): const FakeCell('x')}),
    ),
    inRescue: true,
  );

  /// A game with chance saved after [played] moves on a row of [cells], of
  /// which the last [undone] were undone (D-107, RN-COM-61).
  static SavedGame<FakeSeededState> savedGameWithChance({
    int played = 1,
    int undone = 0,
    int cells = defaultCells,
  }) => _saved(
    _movesOf(rulesWithChance, startWithChance(cells: cells), played),
    undone,
  );

  /// The states of a game that plays [played] moves from [start]:
  /// `[S0, S1, …, Sn]`.
  static List<S> _movesOf<S extends GameState<FakeCoord, FakeCell>>(
    GameRules<FakeCoord, FakeCell, FakeMove, S> rules,
    S start,
    int played,
  ) {
    final states = [start];
    for (var cell = 0; cell < played; cell++) {
      final turn = rules.playTurn(states.last, FakeMove(FakeCoord(cell, 0)));
      states.add(switch (turn) {
        PlayedTurn(:final state, outcome: Ongoing()) => state,
        PlayedTurn(:final outcome) => throw ArgumentError.value(
          played,
          'played',
          'move ${cell + 1} ended the game ($outcome): it cannot continue',
        ),
        RejectedTurn(:final reason) => throw ArgumentError.value(
          played,
          'played',
          'move ${cell + 1} was rejected: $reason',
        ),
      });
    }
    return states;
  }

  static SavedGame<S> _saved<S>(
    List<S> states,
    int undone, {
    Duration? activeTime,
  }) {
    final played = states.length - 1;
    if (undone < 0 || undone > played) {
      throw ArgumentError.value(undone, 'undone', 'must be 0 to $played');
    }
    final at = played - undone;
    return SavedGame(
      states[at],
      undo: UndoSnapshot(
        undoStates: List.unmodifiable(states.sublist(0, at)),
        redoStates: List.unmodifiable(states.sublist(at + 1)),
      ),
      activeTime: activeTime,
    );
  }
}
