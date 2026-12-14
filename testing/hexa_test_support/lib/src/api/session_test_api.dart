import 'dart:async';

import 'package:hexa_engine/hexa_engine.dart';
import 'package:test/test.dart';

import '../engine/fake_cell.dart';
import '../engine/fake_clock.dart';
import '../engine/fake_coord.dart';
import '../engine/fake_rules.dart';
import '../mothers/snapshot_mother.dart';

typedef _Engine = GameEngine<FakeCoord, FakeCell, FakeMove, FakeState>;
typedef _Session = GameSession<FakeCoord, FakeCell, FakeMove, FakeState>;

/// A game session as a test sees it (D-176, ESTRATEGIA-PRUEBAS §5.1): the
/// engine with only the capabilities the game has (D-33), what it saves and
/// how a saved game continues (D-111, D-113).
///
/// A test only says what happens: `given…` sets the game up and returns this
/// API so the calls chain; a single `when…` creates the session, undoes or
/// redoes through it, or saves the game; and `then…` checks what is visible
/// afterwards: the capabilities, the state, the active time and what the
/// save keeps. This class builds the rules, the engine, its history, its
/// timer with a [FakeClock] and the session as a variant's factory does, so
/// a constructor that changes is fixed here and in no test (Martin, cap. 28,
/// p. 252).
///
/// The game is a row of cells from [SnapshotMother]: a move puts a piece on
/// an empty cell, named by its index in the row. A test names a state by the
/// order in which the game reached it, from 0, and calls it a move, as
/// [UndoTestApi] does: first the states of the saved game it continues, from
/// what it can undo to what it can redo, or only the start of a new game;
/// then the state of each turn played. A saved game continues paused, with
/// its history and its active time (D-111).
///
/// The `when…` builds the session, runs what the `given…` left for it and
/// then does its action. The engine is closed when the test ends.
final class SessionTestApi {
  /// The clock does not start at zero, so a timer that took the clock's
  /// reading for the time played would fail.
  final _clock = FakeClock(startMillis: 1000);

  // What the `given…` set before the game is built.
  bool _canUndo = false;
  bool _canRedo = false;
  bool _isTimed = false;
  int _cells = SnapshotMother.defaultCells;
  FakePowers? _powers;
  SavedGame<FakeState>? _saved;

  // What the `given…` do on the game once it is built, in order.
  final _steps = <void Function()>[];

  bool _acted = false;
  _Engine? _engine;
  UndoHistory<FakeMove, FakeState>? _history;
  ActiveTimer? _timer;
  _Session? _session;
  SavedGame<FakeState>? _saveOfTheWhen;

  /// Every state the game reached, in order.
  final _reached = <FakeState>[];
  StreamSubscription<Object?>? _commits;

  /// The game can undo its turns (RN-COM-60).
  SessionTestApi givenTheGameCanUndo() {
    _beforeTheGameIsBuilt('givenTheGameCanUndo');
    _canUndo = true;
    return this;
  }

  /// The game can undo its turns and redo the undone ones (RN-COM-60).
  SessionTestApi givenTheGameCanRedo() {
    _beforeTheGameIsBuilt('givenTheGameCanRedo');
    _canUndo = true;
    _canRedo = true;
    return this;
  }

  /// The game offers powers and has a row of [cells] cells.
  SessionTestApi givenAGameWithPowers({
    int cells = SnapshotMother.defaultCells,
  }) {
    _beforeTheGameIsBuilt('givenAGameWithPowers');
    _powers = const FakePowers();
    _cells = cells;
    return this;
  }

  /// The game measures its active time (RN-COM-52).
  SessionTestApi givenTheGameIsTimed() {
    _beforeTheGameIsBuilt('givenTheGameIsTimed');
    _isTimed = true;
    return this;
  }

  /// The game continues from [saved], paused, with the history and the
  /// active time it kept (D-111, D-113).
  SessionTestApi givenASavedGame(SavedGame<FakeState> saved) {
    _beforeTheGameIsBuilt('givenASavedGame');
    if (_saved != null) {
      throw StateError('givenASavedGame: a test continues one saved game');
    }
    _saved = saved;
    return this;
  }

  /// The player put a piece on [cell].
  SessionTestApi givenThePlayerPlayed(int cell) =>
      _step('givenThePlayerPlayed', () => _played(_on(cell)));

  /// The player already used [power] on [cell] (defaults to the first cell).
  SessionTestApi givenThePlayerUsedPower(FakePower power, {int cell = 0}) =>
      _step(
        'givenThePlayerUsedPower',
        () => _played(FakeMove.usePower(power, FakeCoord(cell, 0))),
      );

  /// The player paused the game.
  SessionTestApi givenThePlayerPaused() =>
      _step('givenThePlayerPaused', () => _theEngine.pause());

  /// The player undid the last turn through the session.
  SessionTestApi givenThePlayerUndid() =>
      _step('givenThePlayerUndid', () => _itsUndo.undo());

  /// The player resumed the game.
  SessionTestApi givenThePlayerResumed() =>
      _step('givenThePlayerResumed', () => _theEngine.resume());

  /// [duration] passed on the clock.
  SessionTestApi givenTimePassed(Duration duration) =>
      _step('givenTimePassed', () => _clock.advance(duration));

  /// The session is created with the capabilities of the game.
  Future<void> whenTheSessionIsCreated() async {
    if (_steps.isNotEmpty) {
      throw StateError('whenTheSessionIsCreated: nothing is done before it');
    }
    await _when(
      'whenTheSessionIsCreated',
      _createTheSession,
      createsTheSession: false,
    );
  }

  /// The player undoes the last turn through the session.
  Future<void> whenThePlayerUndoes() =>
      _when('whenThePlayerUndoes', () => _itsUndo.undo());

  /// The player redoes the last undone turn through the session.
  Future<void> whenThePlayerRedoes() =>
      _when('whenThePlayerRedoes', () => _itsUndo.redo());

  /// The player uses a power that keeps the board.
  Future<void> whenThePlayerObservesTheBoard() => _when(
    'whenThePlayerObservesTheBoard',
    () => _played(const FakeMove.usePower(FakePower.observe, FakeCoord(0, 0))),
  );

  /// The player uses [power] on the first cell.
  Future<void> whenThePlayerUsesPower(FakePower power) => _when(
    'whenThePlayerUsesPower',
    () => _played(FakeMove.usePower(power, const FakeCoord(0, 0))),
  );

  /// The player prepares and commits [power] on the first cell, capturing
  /// [GameSession.snapshotAfter] before the engine publishes the turn.
  Future<void> whenThePlayerCommitsPreparedPower(FakePower power) =>
      _when('whenThePlayerCommitsPreparedPower', () async {
        await _theEngine.submitWith<void>(
          FakeMove.usePower(power, const FakeCoord(0, 0)),
          (play) async {
            final result = await play();
            if (result case final AcceptedMove<FakeCoord, FakeState> turn) {
              _saveOfTheWhen = _theSession.snapshotAfter(
                turn,
                changesBoard: power.spec.changesBoard,
              );
            }
          },
        );
      });

  /// The player resumes a session.
  Future<void> whenThePlayerResumes() =>
      _when('whenThePlayerResumes', () => _theEngine.resume());

  /// The game is saved (RN-COM-33).
  Future<void> whenTheGameIsSaved() => _when(
    'whenTheGameIsSaved',
    () => _saveOfTheWhen = _theSession.snapshot(),
  );

  /// The session plays the very engine of the game.
  void thenTheSessionPlaysTheGame() {
    expect(identical(_theSession.engine, _theEngine), isTrue);
  }

  /// The session offers no undo (D-33).
  void thenTheSessionHasNoUndo() {
    expect(_theSession.undo, isNull);
  }

  /// The session offers no active time (D-33).
  void thenTheSessionHasNoTimer() {
    expect(_theSession.timer, isNull);
  }

  /// The session supplies the configured power capability.
  void thenTheSessionOffersItsPowers() {
    expect(_theSession.powers, same(_powers));
  }

  /// The session offers no powers.
  void thenTheSessionHasNoPowers() {
    expect(_theSession.powers, isNull);
  }

  /// The session offers the very history of the game as its undo (D-33).
  void thenTheSessionUndoesWithTheHistoryOfTheGame() {
    final history = _history ?? fail('The game cannot undo');
    expect(identical(_theSession.undo, history), isTrue);
  }

  /// The session offers the very timer of the game as its active time
  /// (D-33).
  void thenTheSessionTimesWithTheTimerOfTheGame() {
    final timer = _timer ?? fail('The game is not timed');
    expect(identical(_theSession.timer, timer), isTrue);
  }

  /// The engine has the very state it started with.
  void thenTheGameIsAtTheStart() => thenTheGameIsTheOneAfterMove(0);

  /// The first cell has the piece restored by undo.
  void thenTheFirstCellIsOccupied() {
    expect(_theEngine.state.board.cell(const FakeCoord(0, 0)), isNotNull);
  }

  /// The current state has the same step trace as after turn [move], proving
  /// redo restored the state produced by a non-board power (RN-POD-03).
  void thenTheStateMatchesStepsAfterMove(int move) {
    expect(_theEngine.state.steps, _after(move).steps);
  }

  /// The engine has the very state that move [move] reached.
  void thenTheGameIsTheOneAfterMove(int move) {
    expect(
      identical(_theEngine.state, _after(move)),
      isTrue,
      reason: 'The game is not the very state after move $move',
    );
  }

  /// A turn can be undone through the session.
  void thenATurnCanBeUndone() {
    expect(_itsUndo.canUndo, isTrue);
  }

  /// How many turns are currently available to undo.
  void thenTheGameCanUndoTurns(int turns) {
    expect(_itsUndo.undoSteps, turns);
  }

  /// No turn can be undone right now.
  void thenNoTurnCanBeUndone() {
    expect(_itsUndo.canUndo, isFalse);
  }

  /// No move can be redone.
  void thenNoTurnCanBeRedone() {
    expect(_itsUndo.canRedo, isFalse);
  }

  /// The game allows at most [limit] power uses.
  void thenThePowerLimitIs(int limit) {
    expect(_theSession.powers?.maxPowers(_theEngine.state), limit);
  }

  /// The game has used [uses] powers.
  void thenTheGameHasUsedPowers(int uses) {
    expect(_theSession.powers?.powersUsed(_theEngine.state), uses);
  }

  /// The game is in [phase].
  void thenThePhaseIs(GamePhase phase) {
    expect(_theEngine.phase, phase);
  }

  /// The session says the game has been played for [duration] (RN-COM-52).
  void thenTheActiveTimeIs(Duration duration) {
    expect(_itsTimer.activeTime, duration);
  }

  /// The save keeps the very state the game has (RN-COM-33).
  void thenTheSaveKeepsTheGame() {
    expect(identical(_save.state, _theEngine.state), isTrue);
  }

  /// The save records whether the game was waiting for rescue.
  void thenTheSaveRecordsRescue(bool inRescue) {
    expect(_save.inRescue, inRescue);
  }

  /// The save keeps no undo history (D-113).
  void thenTheSaveKeepsNoHistory() {
    expect(_save.undo, isNull);
  }

  /// The save keeps no active time (D-113).
  void thenTheSaveKeepsNoActiveTime() {
    expect(_save.activeTime, isNull);
  }

  /// The save keeps, to undo, the very states that [moves] reached, oldest
  /// first (D-107).
  void thenTheSaveUndoesTo(List<int> moves) {
    expect(_savedHistory.undoStates, _theVeryStatesAfter(moves));
  }

  /// The save keeps, to redo, the very states that [moves] reached, in the
  /// order they are redone (D-107).
  void thenTheSaveRedoesTo(List<int> moves) {
    expect(_savedHistory.redoStates, _theVeryStatesAfter(moves));
  }

  /// The save keeps [duration] as the active time (D-113).
  void thenTheSaveKeepsTheActiveTime(Duration duration) {
    expect(_save.activeTime, duration);
  }

  /// The save keeps exactly what the saved game of the `given…` kept: the
  /// same state, the same history and the same active time (D-113).
  void thenTheSaveIsTheOneItContinued() {
    final saved = _saved ?? fail('No given… continued a saved game');
    expect(identical(_save.state, saved.state), isTrue);
    final history = saved.undo ?? fail('The saved game keeps no history');
    expect(_savedHistory.undoStates, _theVeryStates(history.undoStates));
    expect(_savedHistory.redoStates, _theVeryStates(history.redoStates));
    expect(_save.activeTime, saved.activeTime);
  }

  /// Builds the game and its session, runs the steps of the `given…`, then
  /// does [action].
  Future<void> _when(
    String name,
    void Function() action, {
    bool createsTheSession = true,
  }) async {
    _beforeTheFirstWhen(name);
    _checkTheSavedGame();
    final saved = _saved ?? SavedGame(SnapshotMother.start(cells: _cells));
    final rules = FakeRules(powers: _powers);
    final engine = _engine = _saved == null
        ? GameEngine(rules, saved.state, powers: _powers)
        : GameEngine.paused(
            rules,
            saved.state,
            powers: _powers,
            inRescue: saved.inRescue,
          );
    addTearDown(_end);
    _reached.addAll([
      ...?saved.undo?.undoStates,
      saved.state,
      ...?saved.undo?.redoStates,
    ]);
    _commits = engine.committedTurns.listen((turn) => _reached.add(turn.after));
    if (_canUndo) {
      _history = UndoHistory(
        engine,
        allowsRedo: _canRedo,
        from: saved.undo,
        carryOver: _powers == null ? null : _keepPowerUses,
      );
    }
    if (_isTimed) {
      _timer = ActiveTimer(
        engine,
        _clock,
        elapsed: saved.activeTime ?? Duration.zero,
      );
    }
    if (createsTheSession) _createTheSession();
    for (final step in _steps) {
      step();
    }
    action();
  }

  /// A saved game keeps only what the capabilities of its game save
  /// (D-113): a combination of `given…` that says otherwise throws, rather
  /// than drop what was saved.
  void _checkTheSavedGame() {
    final saved = _saved;
    if (saved == null) return;
    if (saved.undo != null && !_canUndo) {
      throw StateError(
        'givenASavedGame: it keeps a history, the game cannot undo',
      );
    }
    if (saved.activeTime != null && !_isTimed) {
      throw StateError(
        'givenASavedGame: it keeps an active time, the game is not timed',
      );
    }
  }

  void _createTheSession() {
    _session = GameSession(_theEngine, undo: _history, timer: _timer);
  }

  Future<void> _end() async {
    await _commits?.cancel();
    await _engine?.close();
  }

  SessionTestApi _step(String name, void Function() step) {
    _beforeTheFirstWhen(name);
    _steps.add(step);
    return this;
  }

  void _beforeTheGameIsBuilt(String name) {
    _beforeTheFirstWhen(name);
    if (_steps.isNotEmpty) {
      throw StateError('$name: it goes before what the player did');
    }
  }

  void _beforeTheFirstWhen(String name) {
    if (_acted) {
      throw StateError('$name: a test has a single when… (Khorikov, p. 43-44)');
    }
    if (name.startsWith('when')) _acted = true;
  }

  _Engine get _theEngine => _engine ?? fail('No when… built the game');

  _Session get _theSession => _session ?? fail('No when… built the session');

  IUndoable get _itsUndo => _theSession.undo ?? fail('The session has no undo');

  ITimed get _itsTimer => _theSession.timer ?? fail('The session has no timer');

  SavedGame<FakeState> get _save =>
      _saveOfTheWhen ?? fail('No when… saved the game');

  UndoSnapshot<FakeState> get _savedHistory =>
      _save.undo ?? fail('The save keeps no history');

  FakeState _after(int move) {
    if (move < 0 || move >= _reached.length) {
      fail('The game reached moves 0 to ${_reached.length - 1}, not $move');
    }
    return _reached[move];
  }

  Matcher _theVeryStatesAfter(List<int> moves) =>
      _theVeryStates([for (final move in moves) _after(move)]);

  Matcher _theVeryStates(List<FakeState> states) => pairwiseCompare(
    states,
    (FakeState expected, FakeState actual) => identical(actual, expected),
    'the very state',
  );

  /// Plays on [cell] for a `given…`, which says the move was played: a
  /// rejected move fails the test, since the game would not be the one the
  /// test describes.
  void _played(FakeMove move) {
    if (_theEngine.submit(move) case RejectedMove(:final reason)) {
      fail('The move $move was rejected: $reason');
    }
  }

  static FakeState _keepPowerUses(FakeState restored, FakeState current) =>
      FakeState(
        restored.board,
        score: restored.score,
        steps: restored.steps,
        powersUsed: current.powersUsed,
      );

  static FakeMove _on(int cell) => FakeMove(FakeCoord(cell, 0));
}
