import 'dart:async';

import 'package:hexa_engine/hexa_engine.dart';
import 'package:test/test.dart';

import '../engine/fake_cell.dart';
import '../engine/fake_clock.dart';
import '../engine/fake_coord.dart';
import '../engine/fake_rules.dart';
import '../mothers/snapshot_mother.dart';

typedef _Engine = GameEngine<FakeCoord, FakeCell, FakeMove, FakeState>;

/// The active time of a game as a test sees it (D-176, ESTRATEGIA-PRUEBAS
/// §5.1): it runs while the game is played and stops while it is paused,
/// once it is over and once the engine is closed (RN-COM-52, D-106, D-111).
///
/// A test only says what happens: `given…` sets the game up and returns this
/// API so the calls chain; a single `when…` lets time pass, plays, undoes or
/// creates the timer; and `then…` checks the active time or the phase. This
/// class builds the rules, the engine, the timer and a [FakeClock] that only
/// moves when a test says so, so no test waits for real time and a
/// constructor that changes is fixed here and in no test (Martin, cap. 28,
/// p. 252).
///
/// The game is a row of cells from [SnapshotMother]: a move puts a piece on
/// an empty cell, named by its index in the row, and a full board is a
/// defeat. Its history undoes only the last turn: enough to show that undo
/// never gives time back. The clock does not start at zero, so a timer that took the clock's
/// reading for the time played would fail.
///
/// The `when…` builds the engine and the timer, runs what the `given…` left
/// for it and then does its action, so the time that a `given…` lets pass
/// counts. An error of the `when…` is kept for [thenTheTimerIsRefused]; if
/// no `then…` expected it, the test fails when it ends. The engine is closed
/// when the test ends.
final class TimerTestApi {
  final _clock = FakeClock(startMillis: 1000);

  // What the `given…` set before the game is built.
  int? _cells;
  bool Function(FakeState state)? _victoryWhen;
  bool _canKeepPlaying = false;
  Duration? _eachTurnTakes;
  Duration _playedBefore = Duration.zero;
  bool _continues = false;

  // What the `given…` do on the game once it is built, in order.
  final _steps = <FutureOr<void> Function()>[];

  bool _acted = false;
  _Engine? _engine;
  UndoHistory<FakeMove, FakeState>? _history;
  ActiveTimer? _timer;

  Object? _error;
  bool _errorExpected = false;

  /// The game is a row of [cells] empty cells.
  TimerTestApi givenAGameOf(int cells) {
    _beforeTheGameIsBuilt('givenAGameOf');
    _cells = cells;
    return this;
  }

  /// Every move wins the game; with [canKeepPlaying], the victory lets the
  /// player go on (RN-COM-31).
  TimerTestApi givenEveryMoveWins({bool canKeepPlaying = false}) {
    _beforeTheGameIsBuilt('givenEveryMoveWins');
    _victoryWhen = (_) => true;
    _canKeepPlaying = canKeepPlaying;
    return this;
  }

  /// Each turn takes [duration] to be resolved (D-106).
  TimerTestApi givenEachTurnTakes(Duration duration) {
    _beforeTheGameIsBuilt('givenEachTurnTakes');
    _eachTurnTakes = duration;
    return this;
  }

  /// The game had already been played for [duration] when the timer starts:
  /// the time saved with a game that continues (D-37).
  TimerTestApi givenTheGameWasAlreadyPlayedFor(Duration duration) {
    _beforeTheGameIsBuilt('givenTheGameWasAlreadyPlayedFor');
    _playedBefore = duration;
    return this;
  }

  /// The game is a saved one that continues, so it starts paused (D-111).
  TimerTestApi givenTheGameContinuesFromASave() {
    _beforeTheGameIsBuilt('givenTheGameContinuesFromASave');
    _continues = true;
    return this;
  }

  /// [duration] passed on the clock.
  TimerTestApi givenTimePassed(Duration duration) =>
      _step('givenTimePassed', () => _clock.advance(duration));

  /// The player put a piece on [cell].
  TimerTestApi givenThePlayerPlayed(int cell) =>
      _step('givenThePlayerPlayed', () => _played(_theEngine, cell));

  /// The player paused the game.
  TimerTestApi givenThePlayerPaused() =>
      _step('givenThePlayerPaused', () => _theEngine.pause());

  /// The player resumed the game.
  TimerTestApi givenThePlayerResumed() =>
      _step('givenThePlayerResumed', () => _theEngine.resume());

  /// The player chose to keep playing after a victory.
  TimerTestApi givenThePlayerContinued() =>
      _step('givenThePlayerContinued', () => _theEngine.continuePlaying());

  /// Something read the active time, as the screen does when it redraws.
  TimerTestApi givenTheTimeWasRead() =>
      _step('givenTheTimeWasRead', () => _theTimer.activeTime);

  /// The engine was closed.
  TimerTestApi givenTheEngineWasClosed() =>
      _step('givenTheEngineWasClosed', () => _theEngine.close());

  /// The timer is created on the game.
  Future<void> whenTheTimerIsCreated() async {
    if (_steps.isNotEmpty) {
      throw StateError('whenTheTimerIsCreated: nothing is done before it');
    }
    await _when(
      'whenTheTimerIsCreated',
      () => _createTheTimer(_theEngine),
      createsTheTimer: false,
    );
  }

  /// [duration] passes on the clock.
  Future<void> whenTimePasses(Duration duration) =>
      _when('whenTimePasses', () => _clock.advance(duration));

  /// The player puts a piece on [cell].
  Future<void> whenThePlayerPlays(int cell) =>
      _when('whenThePlayerPlays', () => _theEngine.submit(_on(cell)));

  /// The player undoes the last turn.
  Future<void> whenThePlayerUndoes() =>
      _when('whenThePlayerUndoes', () => _theHistory.undo());

  /// The game has been played for [duration] (RN-COM-52).
  void thenTheActiveTimeIs(Duration duration) {
    expect(_theTimer.activeTime, duration);
  }

  /// The game is in [phase] (RN-COM-30).
  void thenThePhaseIs(GamePhase phase) {
    expect(_theEngine.phase, phase);
  }

  /// The timer refused to be created with an [ArgumentError].
  void thenTheTimerIsRefused() {
    _errorExpected = true;
    expect(_error, isA<ArgumentError>());
  }

  /// Builds the game and its timer, runs the steps of the `given…`, then
  /// does [action].
  Future<void> _when(
    String name,
    FutureOr<void> Function() action, {
    bool createsTheTimer = true,
  }) async {
    _beforeTheFirstWhen(name);
    final engine = _engine = _build();
    addTearDown(_end);
    _history = UndoHistory(engine, limit: 1);
    if (createsTheTimer) _createTheTimer(engine);
    for (final step in _steps) {
      await step();
    }
    try {
      await action();
    } on Object catch (error) {
      _error = error;
    }
  }

  _Engine _build() {
    final rules = FakeRules(
      victoryWhen: _victoryWhen,
      canContinue: _canKeepPlaying,
      onApply: switch (_eachTurnTakes) {
        final duration? => () => _clock.advance(duration),
        null => null,
      },
    );
    final start = SnapshotMother.start(
      cells: _cells ?? SnapshotMother.defaultCells,
    );
    return _continues
        ? GameEngine.paused(rules, start)
        : GameEngine(rules, start);
  }

  void _createTheTimer(_Engine engine) {
    _timer = ActiveTimer(engine, _clock, elapsed: _playedBefore);
  }

  Future<void> _end() async {
    await _engine?.close();
    if (_error != null && !_errorExpected) {
      fail('The when… failed and no then… expected it: $_error');
    }
  }

  TimerTestApi _step(String name, FutureOr<void> Function() step) {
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

  UndoHistory<FakeMove, FakeState> get _theHistory =>
      _history ?? fail('No when… built the game');

  ActiveTimer get _theTimer => _timer ?? fail('The timer was not created');

  /// Plays on [cell] for a `given…`, which says the move was played: a
  /// rejected move fails the test, since the game would not be the one the
  /// test describes.
  static void _played(_Engine engine, int cell) {
    if (engine.submit(_on(cell)) case RejectedMove(:final reason)) {
      fail('givenThePlayerPlayed: the move on $cell was rejected: $reason');
    }
  }

  static FakeMove _on(int cell) => FakeMove(FakeCoord(cell, 0));
}
