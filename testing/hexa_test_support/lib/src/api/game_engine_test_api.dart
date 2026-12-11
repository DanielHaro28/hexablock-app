import 'dart:async';

import 'package:hexa_engine/hexa_engine.dart';
import 'package:test/test.dart';

import '../engine/fake_cell.dart';
import '../engine/fake_coord.dart';
import '../engine/fake_rules.dart';
import '../mothers/board_mother.dart';

typedef _Engine = GameEngine<FakeCoord, FakeCell, FakeMove, FakeState>;
typedef _Rules = GameRules<FakeCoord, FakeCell, FakeMove, FakeState>;
typedef _Event = GameEvent<FakeCoord>;
typedef _Commit = MoveCommand<FakeMove, FakeState>;

/// A step that a `given…` runs on the engine, before the `when…`.
typedef _Step = FutureOr<void> Function(_Engine engine);

/// The engine and its rules as a test sees them (D-176, ESTRATEGIA-PRUEBAS
/// §5.1).
///
/// A test only says what happens: `given…` sets the game up and returns this
/// API so the calls chain; a single `when…` plays a turn, by the rules alone
/// (`whenTheRules…`, the Template Method of D-36) or by the engine on top of
/// them, or does something else with the engine (pause, restore, close…);
/// and `then…` checks what is visible afterwards: the result, the state, the
/// phase, and what the engine published and committed. This class builds the
/// rules, the engine and their listeners, so a constructor that changes is
/// fixed here and in no test (Martin, cap. 28, p. 252).
///
/// The game is a row of cells played with [FakeRules]: a move puts a piece
/// on an empty cell, a full board is a defeat, and a cell is named by its
/// index in the row. The `when…` builds the engine, runs what the `given…`
/// left for it, starts listening to its three streams and then does its
/// action: what the `given…` published does not count. A call the engine
/// refuses with an error is kept for [thenTheCallIsRefused]; if no `then…`
/// expected it, the test fails when it ends. The engine is closed when the
/// test ends.
///
/// The rules have test hooks (D-56): they say whether the rules applied a move
/// ([thenTheRulesAppliedNothing]), which phase they saw while resolving and which
/// states they evaluated. That is the contract of the turn's skeleton with
/// each variant (D-36): there is no other place where it is visible.
final class GameEngineTestApi {
  /// A cell that is on no board.
  static const _offTheBoard = FakeCoord(9, 9);

  // What the `given…` set before the rules and the engine are built.
  int _cells = 3;
  final _taken = <int>{};
  int _pointsPerTurn = 0;
  bool Function(FakeState state)? _victoryWhen;
  bool _canKeepPlaying = false;
  bool _rulesBreak = false;
  bool _onlyTheRequiredSteps = false;
  bool _startsPaused = false;
  FakePowers? _powers;
  int? _cellTriedWhileResolving;
  void Function(_Engine engine)? _listenerTriesTo;
  void Function(_Engine engine)? _commitListenerTriesTo;

  // What the `given…` do on the engine once it is built, in order.
  final _steps = <_Step>[];

  /// What the rules throw after [givenTheRulesBreak].
  final _brokenRule = _BrokenRule();

  // What the hooks of the rules saw.
  var _stepsRun = 0;
  final _phasesSeenWhileResolving = <GamePhase>[];
  final _movesTriedWhileResolving = <MoveResult<FakeCoord, FakeState>>[];
  final _evaluated = <List<String>>[];

  _Rules? _builtRules;
  FakeState? _builtStart;
  _Engine? _engine;
  bool _acted = false;
  FakeState? _stateBefore;

  // What the engine published and committed since the action.
  final _published = <_Event>[];
  final _publishedLater = <_Event>[];
  final _committed = <_Commit>[];
  final _publishedAtEachCommit = <int>[];
  final _subscriptions = <StreamSubscription<Object?>>[];
  List<_Event>? _publishedWhenTheCallReturned;
  List<_Event>? _publishedLaterWhenTheCallReturned;
  bool _publishedIsDone = false;
  bool _publishedLaterIsDone = false;
  bool _committedIsDone = false;
  var _listenerCalls = 0;
  final _listenerRefusals = <StateError>[];

  // What the action returned.
  MoveResult<FakeCoord, FakeState>? _move;
  TurnResult<FakeCoord, FakeState>? _turn;
  bool _checked = false;
  RejectionReason? _checkFound;
  bool? _valid;
  Object? _error;
  bool? _turnStayedPrivate;
  bool _errorExpected = false;

  /// The game is a row of [cells] empty cells (3 if no test says otherwise).
  GameEngineTestApi givenAGameOf(int cells) {
    _beforeTheRulesAreBuilt('givenAGameOf');
    _cells = cells;
    return this;
  }

  /// [cell] already has a piece when the game starts.
  GameEngineTestApi givenTheCellIsTaken(int cell) {
    _beforeTheRulesAreBuilt('givenTheCellIsTaken');
    _taken.add(cell);
    return this;
  }

  /// Every turn adds [points] to the score.
  GameEngineTestApi givenEveryTurnScores(int points) {
    _beforeTheRulesAreBuilt('givenEveryTurnScores');
    _pointsPerTurn = points;
    return this;
  }

  /// Every move wins the game; with [canKeepPlaying], the victory lets the
  /// player go on (RN-COM-31).
  GameEngineTestApi givenEveryMoveWins({bool canKeepPlaying = false}) {
    _beforeTheRulesAreBuilt('givenEveryMoveWins');
    _victoryWhen = (_) => true;
    _canKeepPlaying = canKeepPlaying;
    return this;
  }

  /// The game is won when the board is full, which is also when no move is
  /// left (RN-COM-23).
  GameEngineTestApi givenTheGameIsWonWhenTheBoardIsFull() {
    _beforeTheRulesAreBuilt('givenTheGameIsWonWhenTheBoardIsFull');
    _victoryWhen = (state) => state.board.isFull;
    return this;
  }

  /// A step of the rules throws an error of its own, as a bug would.
  GameEngineTestApi givenTheRulesBreak() {
    _beforeTheRulesAreBuilt('givenTheRulesBreak');
    _rulesBreak = true;
    return this;
  }

  /// The rules implement only the steps every variant must: which moves are
  /// valid, why one is rejected and what it does to the board (D-36).
  GameEngineTestApi givenRulesWithOnlyTheRequiredSteps() {
    _beforeTheRulesAreBuilt('givenRulesWithOnlyTheRequiredSteps');
    _onlyTheRequiredSteps = true;
    return this;
  }

  /// While they play a turn, the rules try to play a move on [cell] through
  /// the engine (RN-COM-24).
  GameEngineTestApi givenTheRulesTryToPlayWhileResolving(int cell) {
    _beforeTheRulesAreBuilt('givenTheRulesTryToPlayWhileResolving');
    _cellTriedWhileResolving = cell;
    return this;
  }

  /// The engine starts paused, as a saved game is continued (D-111).
  GameEngineTestApi givenTheGameStartsPaused() {
    _beforeTheRulesAreBuilt('givenTheGameStartsPaused');
    _startsPaused = true;
    return this;
  }

  /// The game offers its powers with a shared use limit.
  GameEngineTestApi givenPowersWithLimit(int limit) {
    _beforeTheRulesAreBuilt('givenPowersWithLimit');
    _powers = FakePowers(limit: limit);
    return this;
  }

  /// The only cell is filled and the game is waiting for a rescue power.
  GameEngineTestApi givenTheGameIsInRescue({int limit = 2}) =>
      givenAGameOf(1).givenPowersWithLimit(limit).givenThePlayerPlayed(0);

  /// Something that listens to the engine's events as they happen tries to
  /// play a move on [cell] (D-32).
  GameEngineTestApi givenAListenerThatPlays(int cell) =>
      _listener('givenAListenerThatPlays', (e) => e.submit(_on(cell)));

  /// Something that listens to the engine's events as they happen tries to
  /// pause the game (D-32).
  GameEngineTestApi givenAListenerThatPauses() =>
      _listener('givenAListenerThatPauses', (e) => e.pause());

  /// Something that listens to the engine's events as they happen tries to
  /// go back to the start (D-32).
  GameEngineTestApi givenAListenerThatRestoresTheStart() =>
      _listener('givenAListenerThatRestoresTheStart', (e) => e.restore(_start));

  /// Something that listens to the engine's events as they happen tries to
  /// close it (D-32).
  GameEngineTestApi givenAListenerThatClosesTheEngine() =>
      _listener('givenAListenerThatClosesTheEngine', (e) => e.close());

  /// Something that listens to the committed turns tries to pause the game
  /// (D-31).
  GameEngineTestApi givenACommitListenerThatPauses() {
    _beforeTheRulesAreBuilt('givenACommitListenerThatPauses');
    _onlyOneListener('givenACommitListenerThatPauses');
    _commitListenerTriesTo = (e) => e.pause();
    return this;
  }

  /// The player put a piece on [cell].
  GameEngineTestApi givenThePlayerPlayed(int cell) =>
      _step('givenThePlayerPlayed', (e) => e.submit(_on(cell)));

  /// The player already used [power].
  GameEngineTestApi givenThePlayerUsedPower(FakePower power) =>
      _step('givenThePlayerUsedPower', (e) {
        if (e.submit(FakeMove.usePower(power, _at(0))) case RejectedMove(
          :final reason,
        )) {
          fail('The power $power was rejected: $reason');
        }
      });

  /// The player paused the game.
  GameEngineTestApi givenThePlayerPaused() =>
      _step('givenThePlayerPaused', (e) => e.pause());

  /// The player resumed the game.
  GameEngineTestApi givenThePlayerResumed() =>
      _step('givenThePlayerResumed', (e) => e.resume());

  /// The player chose to keep playing after a victory.
  GameEngineTestApi givenThePlayerContinued() =>
      _step('givenThePlayerContinued', (e) => e.continuePlaying());

  /// The engine was closed.
  GameEngineTestApi givenTheEngineIsClosed() =>
      _step('givenTheEngineIsClosed', (e) => e.close());

  /// The engine is created, playing or paused (D-111).
  Future<void> whenTheEngineIsCreated() =>
      _when('whenTheEngineIsCreated', (_) {});

  /// The player puts a piece on [cell].
  Future<void> whenThePlayerPlays(int cell) =>
      _when('whenThePlayerPlays', (e) => _move = e.submit(_on(cell)));

  /// The player uses [power], targeting [cell] if required.
  Future<void> whenThePlayerUsesPower(FakePower power, {int cell = 0}) => _when(
    'whenThePlayerUsesPower',
    (e) => _move = e.submit(FakeMove.usePower(power, _at(cell))),
  );

  /// Prepares a power inside external work, which then confirms or fails.
  Future<void> whenThePlayerTriesToCommitPower({
    bool confirms = true,
    bool commits = true,
  }) => _when('whenThePlayerTriesToCommitPower', (e) async {
    _move = await e.submitWith(FakeMove.usePower(FakePower.clear, _at(0)), (
      play,
    ) async {
      final prepared = await play();
      _turnStayedPrivate =
          identical(e.state, _stateBefore) &&
          _published.isEmpty &&
          _publishedLater.isEmpty &&
          _committed.isEmpty;
      if (!confirms) throw StateError('could not confirm the turn');
      return prepared;
    }, shouldCommit: (_) => commits);
  });

  /// Plays the last move with the application declining all rescue options.
  Future<void> whenThePlayerPlaysWithoutAffordableRescue(int cell) =>
      _when('whenThePlayerPlaysWithoutAffordableRescue', (e) async {
        _move = await e.submitWith(
          _on(cell),
          (play) => play(),
          canRescue: (_) async => false,
        );
      });

  /// The player puts a piece on a cell that is on no board.
  Future<void> whenThePlayerPlaysOffTheBoard() => _when(
    'whenThePlayerPlaysOffTheBoard',
    (e) => _move = e.submit(const FakeMove(_offTheBoard)),
  );

  /// The player pauses the game.
  Future<void> whenThePlayerPauses() =>
      _when('whenThePlayerPauses', (e) => e.pause());

  /// The player resumes the game.
  Future<void> whenThePlayerResumes() =>
      _when('whenThePlayerResumes', (e) => e.resume());

  /// The player chooses to end the game from rescue.
  Future<void> whenThePlayerEndsRescue() =>
      _when('whenThePlayerEndsRescue', (e) => e.endRescue());

  /// The player chooses to keep playing after a victory.
  Future<void> whenThePlayerContinues() =>
      _when('whenThePlayerContinues', (e) => e.continuePlaying());

  /// The game goes back to how it started, as undo does (D-102).
  Future<void> whenTheGameIsRestoredToTheStart() =>
      _when('whenTheGameIsRestoredToTheStart', (e) => e.restore(_start));

  /// The screen asks whether a piece could go on [cell] (D-138).
  Future<void> whenTheMoveIsChecked(int cell) =>
      _when('whenTheMoveIsChecked', (e) => _found(e.check(_on(cell))));

  /// The screen asks whether [power] can be used on [cell].
  Future<void> whenThePowerIsChecked(FakePower power, {int cell = 0}) => _when(
    'whenThePowerIsChecked',
    (e) => _found(e.check(FakeMove.usePower(power, _at(cell)))),
  );

  /// The screen asks whether a piece could go on a cell that is on no board
  /// (D-138).
  Future<void> whenAMoveOffTheBoardIsChecked() => _when(
    'whenAMoveOffTheBoardIsChecked',
    (e) => _found(e.check(const FakeMove(_offTheBoard))),
  );

  /// The engine is closed.
  Future<void> whenTheEngineIsClosed() =>
      _when('whenTheEngineIsClosed', (e) => e.close());

  /// The rules alone play a turn with a piece on [cell], on the game as it
  /// starts (D-36).
  void whenTheRulesPlay(int cell) => _whenTheRules(
    'whenTheRulesPlay',
    () => _turn = _rules.playTurn(_start, _on(cell)),
  );

  /// The rules alone play a turn with a piece on a cell that is on no board.
  void whenTheRulesPlayOffTheBoard() => _whenTheRules(
    'whenTheRulesPlayOffTheBoard',
    () => _turn = _rules.playTurn(_start, const FakeMove(_offTheBoard)),
  );

  /// The rules say whether a piece could go on [cell].
  void whenTheRulesCheck(int cell) => _whenTheRules(
    'whenTheRulesCheck',
    () => _valid = _rules.isValid(_start, _on(cell)),
  );

  /// The engine plays the move (RN-COM-20).
  void thenTheMoveIsAccepted() {
    expect(_lastMove, isA<AcceptedMove<FakeCoord, FakeState>>());
  }

  /// The engine rejects the move because of [reason], a reason of the rules
  /// (D-95).
  void thenTheMoveIsRejectedBecause(RejectionReason reason) {
    expect(_reasonOfTheLastPlay, reason);
  }

  /// The engine or the rules reject the move because [cell] already has a
  /// piece (D-95).
  void thenTheMoveIsRejectedBecauseTheCellIsTaken(int cell) =>
      thenTheMoveIsRejectedBecause(CellOccupied(_at(cell)));

  /// The engine rejects the move because the game is not accepting moves
  /// now (RN-COM-24).
  void thenTheMoveIsRejectedBecauseTheGameIsNotAcceptingMoves() {
    expect(_reasonOfTheLastPlay, isA<NotAcceptingMoves>());
  }

  /// The reason of the rejection reads [text] when it is printed (D-95).
  void thenTheReasonReads(String text) {
    expect(_reasonOfTheLastPlay.toString(), text);
  }

  /// The rules play the turn (RN-COM-20).
  void thenTheTurnIsPlayed() {
    expect(_lastTurn, isA<PlayedTurn<FakeCoord, FakeState>>());
  }

  /// The rules reject the turn and keep the game as it started (RN-COM-21).
  void thenTheTurnIsRejectedAndTheStateIsTheSame() {
    final turn = _lastTurn;
    expect(turn, isA<RejectedTurn<FakeCoord, FakeState>>());
    expect(identical(turn.state, _start), isTrue);
  }

  /// The move or the turn ended with [outcome] (RN-COM-23).
  void thenTheOutcomeIs(GameOutcome outcome) {
    final outcomeOfThePlay = switch ((_turn, _move)) {
      (PlayedTurn(:final outcome), _) => outcome,
      (_, AcceptedMove(:final outcome)) => outcome,
      _ => fail('The last play was not played'),
    };
    expect(outcomeOfThePlay, outcome);
  }

  /// The move or the turn gave [events], in this order (RN-COM-25, D-94).
  void thenTheEventsOfThePlayAre(List<_Event> events) {
    expect(_eventsOfTheLastPlay, events);
  }

  /// The only event of the move says that the rules rejected it, because
  /// [cell] already has a piece (RN-COM-21).
  void thenTheOnlyEventOfThePlayIsThatTheCellIsTaken(int cell) {
    expect(_eventsOfTheLastPlay, [
      MoveRejected<FakeCoord>(CellOccupied(_at(cell))),
    ]);
  }

  /// The only event of the move says that the game refused it, because it is
  /// not accepting moves now (RN-COM-24).
  void thenTheOnlyEventOfThePlayIsTheRefusal() {
    final events = _eventsOfTheLastPlay;
    expect(events, hasLength(1));
    expect(
      events.single,
      isA<MoveRejected<FakeCoord>>().having(
        (event) => event.reason,
        'reason',
        isA<NotAcceptingMoves>(),
      ),
    );
  }

  /// The last event of the move is [event].
  void thenTheLastEventOfThePlayIs(_Event event) {
    expect(_eventsOfTheLastPlay.last, event);
  }

  /// No event of the move says that the score changed (RN-COM-25).
  void thenNoEventOfThePlayChangesTheScore() {
    expect(_eventsOfTheLastPlay.whereType<ScoreChanged<FakeCoord>>(), isEmpty);
  }

  /// Who reads the events of the move cannot change them.
  void thenTheEventsOfThePlayCannotBeChanged() {
    final events = _eventsOfTheLastPlay;
    expect(() => events.add(const FakeEvent('x')), throwsUnsupportedError);
  }

  /// The game is in [phase] (RN-COM-30).
  void thenThePhaseIs(GamePhase phase) {
    expect(_engineAfterTheWhen.phase, phase);
  }

  /// The board has a piece on [cell].
  void thenTheCellIsTaken(int cell) {
    expect(_stateAfterTheWhen.board.cell(_at(cell)), const FakeCell('x'));
  }

  /// [cell] has no piece.
  void thenTheCellIsEmpty(int cell) {
    expect(_stateAfterTheWhen.board.cell(_at(cell)), isNull);
  }

  /// The score is [score].
  void thenTheScoreIs(int score) {
    expect(_stateAfterTheWhen.score, score);
  }

  /// The game state's use count is [uses].
  void thenTheGameHasUsedPowers(int uses) {
    expect(_powers?.powersUsed(_stateAfterTheWhen), uses);
  }

  /// The steps of the rules ran in this order: [steps] (D-36).
  void thenTheStepsRunAre(List<String> steps) {
    expect(_stateAfterTheWhen.steps, steps);
  }

  /// The engine keeps the very state it had before the `when…`.
  void thenTheStateIsUnchanged() {
    expect(identical(_engineAfterTheWhen.state, _stateBefore), isTrue);
  }

  /// The engine has the very state it started with.
  void thenTheStateIsTheStartingOne() {
    expect(identical(_engineAfterTheWhen.state, _start), isTrue);
  }

  /// The engine keeps the very state that the move returned.
  void thenTheStateIsTheOneTheMoveLeft() {
    final move = _lastMove;
    if (move is! AcceptedMove<FakeCoord, FakeState>) {
      fail('The move was not accepted: $move');
    }
    expect(identical(_engineAfterTheWhen.state, move.state), isTrue);
  }

  /// The screen's check finds nothing wrong with the move (D-138).
  void thenTheCheckFindsNothingWrong() {
    expect(_checked, isTrue, reason: 'No move was checked');
    expect(_checkFound, isNull);
  }

  /// The screen's check finds [reason], a reason of the rules (D-138).
  void thenTheCheckFinds(RejectionReason reason) {
    expect(_checkFound, reason);
  }

  /// The screen's check finds that [cell] already has a piece (D-138).
  void thenTheCheckFindsTheCellIsTaken(int cell) =>
      thenTheCheckFinds(CellOccupied(_at(cell)));

  /// The screen's check finds that the game is not accepting moves now.
  void thenTheCheckFindsTheGameIsNotAcceptingMoves() {
    expect(_checkFound, isA<NotAcceptingMoves>());
  }

  /// The rules say the move is valid.
  void thenTheMoveIsValid() {
    expect(_valid, isTrue);
  }

  /// The rules say the move is not valid.
  void thenTheMoveIsNotValid() {
    expect(_valid, isFalse);
  }

  /// The engine refused the call of the `when…` with a [StateError].
  void thenTheCallIsRefused() {
    _errorExpected = true;
    expect(_error, isA<StateError>());
  }

  /// The error the rules threw reaches the caller of the `when…`, the same
  /// one, not another (D-94).
  void thenTheErrorOfTheRulesReachesTheCaller() {
    _errorExpected = true;
    expect(identical(_error, _brokenRule), isTrue, reason: '$_error');
  }

  /// The engine is closed.
  void thenTheEngineIsClosed() {
    expect(_engineAfterTheWhen.isClosed, isTrue);
  }

  /// The engine is still open.
  void thenTheEngineIsOpen() {
    expect(_engineAfterTheWhen.isClosed, isFalse);
  }

  /// The engine published [events] to who listens as they happen, in this
  /// order (D-32).
  void thenTheListenersGot(List<_Event> events) {
    expect(_published, events);
  }

  /// The engine published nothing, neither as it happened nor later.
  void thenNothingWasPublished() {
    expect(_published, isEmpty);
    expect(_publishedLater, isEmpty);
  }

  /// Who listens as things happen got the events of the move before the
  /// move returned (D-32).
  void thenTheListenersGotTheEventsOfThePlayBeforeItReturned() {
    expect(_publishedWhenTheCallReturned, _eventsOfTheLastPlay);
  }

  /// Who listens later got [events], in this order, and none of them before
  /// the call returned (D-32).
  void thenTheLaterListenersGotAfterTheCallReturned(List<_Event> events) {
    expect(_publishedLaterWhenTheCallReturned, isEmpty);
    expect(_publishedLater, events);
  }

  /// Who listens later got the events of the move, and none of them before
  /// the move returned (D-32).
  void thenTheLaterListenersGotTheEventsOfThePlayAfterItReturned() =>
      thenTheLaterListenersGotAfterTheCallReturned(_eventsOfTheLastPlay);

  /// The streams of events, the one as things happen and the later one, are
  /// closed.
  void thenTheEventStreamsAreClosed() {
    expect(_publishedIsDone, isTrue);
    expect(_publishedLaterIsDone, isTrue);
  }

  /// The listener of the `given…` tried every time it was called, and the
  /// engine refused it every time (D-32).
  void thenTheListenerWasRefusedEveryTime() {
    expect(_listenerCalls, greaterThan(0));
    expect(_listenerRefusals, hasLength(_listenerCalls));
  }

  /// External work could see the prepared result without exposing the turn.
  void thenTheTurnStayedPrivateUntilConfirmation() {
    expect(_turnStayedPrivate, isTrue);
  }

  /// No turn was committed (D-31).
  void thenNothingWasCommitted() {
    expect(_committed, isEmpty);
  }

  /// One turn was committed (D-31).
  void thenOneTurnWasCommitted() {
    expect(_committed, hasLength(1));
  }

  /// The committed turn is the move on [cell], from the very state before it
  /// to the very state it left (D-31).
  void thenTheCommittedTurnIsTheMoveOn(int cell) {
    final committed = _committed.single;
    expect(committed.move, _on(cell));
    expect(identical(committed.before, _stateBefore), isTrue);
    expect(identical(committed.after, _engineAfterTheWhen.state), isTrue);
  }

  /// The turn was committed once all its events were published (D-31).
  void thenTheTurnWasCommittedAfterItsEvents() {
    expect(_publishedAtEachCommit, [_eventsOfTheLastPlay.length]);
  }

  /// The stream of committed turns is closed.
  void thenTheCommittedTurnsAreClosed() {
    expect(_committedIsDone, isTrue);
  }

  /// The rules applied no move: a move is checked before it is played (D-36).
  void thenTheRulesAppliedNothing() {
    expect(_stepsRun, 0);
  }

  /// While the rules played the turn, the game was resolving and the move
  /// they tried was rejected because it was not accepting moves (RN-COM-24).
  void thenTheMoveTriedWhileResolvingWasRejected() {
    expect(_phasesSeenWhileResolving, [const ResolvingPhase()]);
    expect(
      _movesTriedWhileResolving.single,
      isA<RejectedMove<FakeCoord, FakeState>>().having(
        (move) => move.reason,
        'reason',
        isA<NotAcceptingMoves>(),
      ),
    );
  }

  /// The rules evaluated one state, the one after every step (RN-COM-23).
  void thenTheRulesEvaluatedOnlyTheStateAfterEveryStep() {
    expect(_evaluated, [
      ['apply', 'resolve', 'afterResolve'],
    ]);
  }

  /// Builds the engine, runs the steps of the `given…`, starts listening,
  /// then does [action] and lets what it published later arrive.
  Future<void> _when(
    String name,
    FutureOr<void> Function(_Engine) action,
  ) async {
    _beforeTheFirstWhen(name);
    final engine = _engine = _startsPaused
        ? GameEngine.paused(_rules, _start, powers: _powers)
        : GameEngine(_rules, _start, powers: _powers);
    addTearDown(_end);
    for (final step in _steps) {
      final done = step(engine);
      if (done is Future<void>) await done;
    }
    await pumpEventQueue();
    _listenTo(engine);
    _stateBefore = engine.state;
    FutureOr<void> done;
    try {
      done = action(engine);
    } on Object catch (error) {
      _error = error;
    }
    _publishedWhenTheCallReturned = [..._published];
    _publishedLaterWhenTheCallReturned = [..._publishedLater];
    if (done is Future<void>) {
      try {
        await done;
      } on Object catch (error) {
        _error = error;
      }
    }
    await pumpEventQueue();
  }

  void _whenTheRules(String name, void Function() action) {
    _beforeTheFirstWhen(name);
    if (_cellTriedWhileResolving != null ||
        _listenerTriesTo != null ||
        _commitListenerTriesTo != null ||
        _startsPaused ||
        _steps.isNotEmpty) {
      throw StateError('$name: the rules play alone, without the engine');
    }
    action();
  }

  void _listenTo(_Engine engine) {
    _subscriptions
      ..add(
        engine.syncEvents.listen(
          _published.add,
          onDone: () => _publishedIsDone = true,
        ),
      )
      ..add(
        engine.events.listen(
          _publishedLater.add,
          onDone: () => _publishedLaterIsDone = true,
        ),
      )
      ..add(
        engine.committedTurns.listen((commit) {
          _committed.add(commit);
          _publishedAtEachCommit.add(_published.length);
          _try(_commitListenerTriesTo, engine);
        }, onDone: () => _committedIsDone = true),
      );
    if (_listenerTriesTo case final tryTo?) {
      _subscriptions.add(engine.syncEvents.listen((_) => _try(tryTo, engine)));
    }
  }

  void _try(void Function(_Engine)? tryTo, _Engine engine) {
    if (tryTo == null) return;
    _listenerCalls++;
    try {
      tryTo(engine);
    } on StateError catch (error) {
      _listenerRefusals.add(error);
    }
  }

  Future<void> _end() async {
    for (final subscription in _subscriptions) {
      await subscription.cancel();
    }
    await _engine?.close();
    if (_error != null && !_errorExpected) {
      fail('The when… failed and no then… expected it: $_error');
    }
  }

  void _found(RejectionReason? reason) {
    _checked = true;
    _checkFound = reason;
  }

  /// The rules, built on the first `when…`.
  _Rules get _rules => _builtRules ??= _onlyTheRequiredSteps
      ? _requiredStepsOnly()
      : FakeRules(
          pointsPerTurn: _pointsPerTurn,
          victoryWhen: (state) {
            _evaluated.add(state.steps);
            return _victoryWhen?.call(state) ?? false;
          },
          canContinue: _canKeepPlaying,
          onApply: _onApply,
          powers: _powers,
        );

  /// The rules of [givenRulesWithOnlyTheRequiredSteps], which have no hooks:
  /// a `given…` that needs one does not go with them.
  _Rules _requiredStepsOnly() {
    if (_pointsPerTurn != 0 ||
        _victoryWhen != null ||
        _rulesBreak ||
        _cellTriedWhileResolving != null) {
      throw StateError(
        'givenRulesWithOnlyTheRequiredSteps: they do not score, win, break or '
        'play while resolving',
      );
    }
    return const _RequiredStepsOnly();
  }

  void _onApply() {
    _stepsRun++;
    if (_rulesBreak) throw _brokenRule;
    final engine = _engine;
    final cell = _cellTriedWhileResolving;
    if (cell != null && engine != null) {
      _phasesSeenWhileResolving.add(engine.phase);
      _movesTriedWhileResolving.add(engine.submit(_on(cell)));
    }
  }

  /// The game as it starts, built on the first `when…`.
  FakeState get _start => _builtStart ??= FakeState(
    BoardMother.empty(width: _cells)
        .withCells({for (final cell in _taken) _at(cell): const FakeCell('x')}),
  );

  GameEngineTestApi _step(String name, _Step step) {
    _beforeTheFirstWhen(name);
    _steps.add(step);
    return this;
  }

  GameEngineTestApi _listener(String name, void Function(_Engine) tryTo) {
    _beforeTheRulesAreBuilt(name);
    _onlyOneListener(name);
    _listenerTriesTo = tryTo;
    return this;
  }

  /// A test has one listener that tries to call the engine, so
  /// [thenTheListenerWasRefusedEveryTime] counts its calls alone.
  void _onlyOneListener(String name) {
    if (_listenerTriesTo != null || _commitListenerTriesTo != null) {
      throw StateError('$name: a test has one listener that calls the engine');
    }
  }

  void _beforeTheRulesAreBuilt(String name) {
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

  _Engine get _engineAfterTheWhen => _engine ?? fail('No engine was built');

  FakeState get _stateAfterTheWhen =>
      _turn?.state ?? (_engine ?? fail('Nothing was played by a when…')).state;

  MoveResult<FakeCoord, FakeState> get _lastMove =>
      _move ?? fail('No move was played by the engine');

  TurnResult<FakeCoord, FakeState> get _lastTurn =>
      _turn ?? fail('No turn was played by the rules');

  List<_Event> get _eventsOfTheLastPlay => switch ((_turn, _move)) {
    (PlayedTurn(:final events), _) => events,
    (_, final MoveResult<FakeCoord, FakeState> move) => move.events,
    _ => fail('Nothing was played'),
  };

  RejectionReason get _reasonOfTheLastPlay => switch ((_turn, _move)) {
    (RejectedTurn(:final reason), _) => reason,
    (_, RejectedMove(:final reason)) => reason,
    _ => fail('The last play was not rejected'),
  };

  static FakeCoord _at(int cell) => FakeCoord(cell, 0);

  static FakeMove _on(int cell) => FakeMove(_at(cell));
}

/// Rules that implement only the steps every variant must, to check the
/// defaults of the optional ones (D-36).
final class _RequiredStepsOnly extends _Rules {
  const _RequiredStepsOnly();

  @override
  Iterable<FakeMove> validMoves(FakeState state) =>
      state.board.emptyCells.map(FakeMove.new);

  @override
  RejectionReason? rejectionOf(FakeState state, FakeMove move) =>
      state.board.cell(move.cell) == null ? null : const InvalidMove();

  @override
  Step<FakeCoord, FakeState> apply(FakeState state, FakeMove move) => Step(
    state.after(
      'apply',
      board: state.board.withCells({move.cell: FakeCell(move.label)}),
    ),
    const [FakeEvent('apply')],
  );
}

/// What broken rules throw: an error of their own, so a test sees that the
/// engine lets it through as it is (D-94).
final class _BrokenRule extends Error {
  @override
  String toString() => 'broken rule';
}
