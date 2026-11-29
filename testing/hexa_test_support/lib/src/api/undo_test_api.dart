import 'dart:async';

import 'package:hexa_engine/hexa_engine.dart';
import 'package:test/test.dart';

import '../engine/fake_cell.dart';
import '../engine/fake_coord.dart';
import '../engine/fake_rules.dart';
import '../engine/fake_seeded.dart';
import '../mothers/snapshot_mother.dart';

typedef _State = GameState<FakeCoord, FakeCell>;
typedef _AnyGame = _Game<_State>;

/// A step that a `given…` runs on the game, before the `when…`.
typedef _Step = void Function(_AnyGame game);

/// Undo and redo as a test sees them (D-176, ESTRATEGIA-PRUEBAS §5.1): the
/// history of the turns (RN-COM-60 to RN-COM-63, D-31, D-32), what it saves
/// and continues from (D-107) and what it carries over (D-109).
///
/// A test only says what happens: `given…` sets the game up and returns this
/// API so the calls chain; a single `when…` plays, undoes, redoes or does
/// something else with the game; and `then…` checks what is visible
/// afterwards: the state, the phase, what can be undone or redone and what
/// the history saves. This class builds the rules, the engine and the
/// history, so a constructor that changes is fixed here and in no test
/// (Martin, cap. 28, p. 252).
///
/// The game is a row of cells from [SnapshotMother]: a move puts a piece on
/// an empty cell, named by its index in the row, and a full board is a
/// defeat. A test names a state by the move that reached it: move 0 is the
/// start, and move `n` is the `n`-th move played in this game, counting the
/// moves of the saved game it continues. The `when…` builds the engine and
/// the history, runs what the `given…` left for it, starts listening to the
/// engine and then does its action: what the `given…` published does not
/// count. An error of the `when…` is kept for [thenTheHistoryIsRefused]; if
/// no `then…` expected it, the test fails when it ends. The engine is closed
/// when the test ends.
final class UndoTestApi {
  /// A cell that is on no board.
  static const _offTheBoard = FakeCoord(9, 9);

  // What the `given…` set before the game is built.
  int _cells = SnapshotMother.defaultCells;
  int? _limit;
  bool _allowsRedo = false;
  bool Function(FakeState state)? _victoryWhen;
  bool _canKeepPlaying = false;
  bool _withChance = false;
  bool _keepsTheMoves = false;
  SavedGame<FakeState>? _saved;
  SavedGame<FakeSeededState>? _savedWithChance;
  void Function(IUndoable history)? _listenerTriesTo;

  // What the `given…` do on the game once it is built, in order.
  final _steps = <_Step>[];

  bool _acted = false;
  _AnyGame? _game;
  _State? _stateBefore;
  UndoSnapshot<_State>? _saveOfTheWhen;

  // What the engine published and committed since the action.
  final _published = <GameEvent<FakeCoord>>[];
  final _committed = <MoveCommand<FakeMove, _State>>[];
  final _subscriptions = <StreamSubscription<Object?>>[];
  var _listenerCalls = 0;
  final _listenerRefusals = <StateError>[];

  Object? _error;
  bool _errorExpected = false;

  /// The game is a row of [cells] empty cells.
  UndoTestApi givenAGameOf(int cells) {
    _beforeTheGameIsBuilt('givenAGameOf');
    _cells = cells;
    return this;
  }

  /// Only the last [turns] turns can be undone (RN-COM-60).
  UndoTestApi givenUndoIsLimitedTo(int turns) {
    _beforeTheGameIsBuilt('givenUndoIsLimitedTo');
    _limit = turns;
    return this;
  }

  /// An undone turn can be redone (RN-COM-60).
  UndoTestApi givenRedoIsAllowed() {
    _beforeTheGameIsBuilt('givenRedoIsAllowed');
    _allowsRedo = true;
    return this;
  }

  /// Every move wins the game; with [canKeepPlaying], the victory lets the
  /// player go on (RN-COM-31).
  UndoTestApi givenEveryMoveWins({bool canKeepPlaying = false}) {
    _beforeTheGameIsBuilt('givenEveryMoveWins');
    _victoryWhen = (_) => true;
    _canKeepPlaying = canKeepPlaying;
    return this;
  }

  /// The game draws each piece with its seeded generator, which is part of
  /// its state (RN-COM-61).
  UndoTestApi givenTheGameDrawsItsPieces() {
    _beforeTheGameIsBuilt('givenTheGameDrawsItsPieces');
    _withChance = true;
    return this;
  }

  /// The game, which draws its pieces, keeps its count of moves when a turn
  /// is undone or redone, as a variant whose moves never go back would
  /// (D-109).
  UndoTestApi givenTheMovesAreKeptAcrossUndo() {
    _beforeTheGameIsBuilt('givenTheMovesAreKeptAcrossUndo');
    _withChance = true;
    _keepsTheMoves = true;
    return this;
  }

  /// The game continues from [saved], with its undo history (D-107).
  UndoTestApi givenASavedGame(SavedGame<FakeState> saved) {
    _beforeTheGameIsBuilt('givenASavedGame');
    _saved = saved;
    return this;
  }

  /// The game with chance continues from [saved], with its undo history
  /// (D-107, RN-COM-61).
  UndoTestApi givenASavedGameWithChance(SavedGame<FakeSeededState> saved) {
    _beforeTheGameIsBuilt('givenASavedGameWithChance');
    _withChance = true;
    _savedWithChance = saved;
    return this;
  }

  /// Something that listens to the engine's events as they happen tries to
  /// undo a turn (D-32).
  UndoTestApi givenAListenerThatUndoes() =>
      _listener('givenAListenerThatUndoes', (history) => history.undo());

  /// Something that listens to the engine's events as they happen tries to
  /// redo a turn (D-32).
  UndoTestApi givenAListenerThatRedoes() =>
      _listener('givenAListenerThatRedoes', (history) => history.redo());

  /// The player put a piece on [cell].
  UndoTestApi givenThePlayerPlayed(int cell) =>
      _step('givenThePlayerPlayed', (game) => game.engine.submit(_on(cell)));

  /// The player undid the last turn.
  UndoTestApi givenThePlayerUndid() =>
      _step('givenThePlayerUndid', (game) => game.history.undo());

  /// The player redid the last undone turn.
  UndoTestApi givenThePlayerRedid() =>
      _step('givenThePlayerRedid', (game) => game.history.redo());

  /// The player paused the game.
  UndoTestApi givenThePlayerPaused() =>
      _step('givenThePlayerPaused', (game) => game.engine.pause());

  /// The player chose to keep playing after a victory.
  UndoTestApi givenThePlayerContinued() =>
      _step('givenThePlayerContinued', (game) => game.engine.continuePlaying());

  /// The last turn the engine committed was undone by itself, without the
  /// history (D-31).
  UndoTestApi givenTheCommittedTurnWasUndone() => _step(
    'givenTheCommittedTurnWasUndone',
    (game) => game.undoTheLastCommitted(),
  );

  /// The history is created on the game.
  Future<void> whenTheHistoryIsCreated() async {
    if (_steps.isNotEmpty) {
      throw StateError('whenTheHistoryIsCreated: nothing is done before it');
    }
    await _when(
      'whenTheHistoryIsCreated',
      (game) => _createTheHistory(game),
      createsTheHistory: false,
    );
  }

  /// The player puts a piece on [cell].
  Future<void> whenThePlayerPlays(int cell) =>
      _when('whenThePlayerPlays', (game) => game.engine.submit(_on(cell)));

  /// The player puts a piece on a cell that is on no board.
  Future<void> whenThePlayerPlaysOffTheBoard() => _when(
    'whenThePlayerPlaysOffTheBoard',
    (game) => game.engine.submit(const FakeMove(_offTheBoard)),
  );

  /// The player undoes the last turn.
  Future<void> whenThePlayerUndoes() =>
      _when('whenThePlayerUndoes', (game) => game.history.undo());

  /// The player redoes the last undone turn.
  Future<void> whenThePlayerRedoes() =>
      _when('whenThePlayerRedoes', (game) => game.history.redo());

  /// The player resumes the game.
  Future<void> whenThePlayerResumes() =>
      _when('whenThePlayerResumes', (game) => game.engine.resume());

  /// The history is saved with the game (D-107).
  Future<void> whenTheHistoryIsSaved() => _when(
    'whenTheHistoryIsSaved',
    (game) => _saveOfTheWhen = game.history.snapshot(),
  );

  /// The engine is closed.
  Future<void> whenTheEngineIsClosed() =>
      _when('whenTheEngineIsClosed', (game) => game.engine.close());

  /// The last turn the engine committed is undone by itself, without the
  /// history (D-31).
  Future<void> whenTheCommittedTurnIsUndone() => _when(
    'whenTheCommittedTurnIsUndone',
    (game) => game.undoTheLastCommitted(),
  );

  /// The last turn the engine committed is redone by itself, without the
  /// history (D-31).
  Future<void> whenTheCommittedTurnIsRedone() => _when(
    'whenTheCommittedTurnIsRedone',
    (game) => game.redoTheLastCommitted(),
  );

  /// The engine has the very state it started with.
  void thenTheGameIsAtTheStart() => thenTheGameIsTheOneAfterMove(0);

  /// The engine has the very state that move [move] reached.
  void thenTheGameIsTheOneAfterMove(int move) {
    expect(
      identical(_state, _after(move)),
      isTrue,
      reason: 'The game is not the very state after move $move',
    );
  }

  /// The engine has a state equal to the one that move [move] reached.
  void thenTheGameEqualsTheOneAfterMove(int move) {
    expect(_state, _after(move));
  }

  /// The board, the score and the generator are the ones that move [move]
  /// reached (D-109).
  void thenTheBoardScoreAndGeneratorAreTheOnesAfterMove(int move) {
    final state = _state;
    final after = _after(move);
    expect(state.board, after.board);
    expect(state.score, after.score);
    expect(_generatorOf(state), _generatorOf(after));
  }

  /// The game with chance counts [moves] moves (D-109).
  void thenTheMovesCountIs(int moves) {
    expect(
      _state,
      isA<FakeSeededState>().having((s) => s.moves, 'moves', moves),
    );
  }

  /// The generator is the one the game started with (RN-COM-61).
  void thenTheGeneratorIsTheStartingOne() {
    expect(_generatorOf(_state), _generatorOf(_after(0)));
  }

  /// The score is [score].
  void thenTheScoreIs(int score) {
    expect(_state.score, score);
  }

  /// The engine keeps the very state it had before the `when…`.
  void thenTheStateIsUnchanged() {
    expect(identical(_state, _stateBefore), isTrue);
  }

  /// The game is in [phase] (RN-COM-30).
  void thenThePhaseIs(GamePhase phase) {
    expect(_gameAfterTheWhen.engine.phase, phase);
  }

  /// [cell] has no piece.
  void thenTheCellIsEmpty(int cell) {
    expect(_state.board.cell(_at(cell)), isNull);
  }

  /// A turn can be undone.
  void thenATurnCanBeUndone() {
    expect(_gameAfterTheWhen.history.canUndo, isTrue);
  }

  /// No turn can be undone.
  void thenNothingCanBeUndone() {
    expect(_gameAfterTheWhen.history.canUndo, isFalse);
  }

  /// A turn can be redone.
  void thenATurnCanBeRedone() {
    expect(_gameAfterTheWhen.history.canRedo, isTrue);
  }

  /// No turn can be redone.
  void thenNothingCanBeRedone() {
    expect(_gameAfterTheWhen.history.canRedo, isFalse);
  }

  /// What the history saves keeps, to undo, the very states that [moves]
  /// reached, oldest first (D-107).
  void thenTheSaveUndoesTo(List<int> moves) {
    expect(_save.undoStates, _theVeryStatesAfter(moves));
  }

  /// What the history saves keeps, to redo, the very states that [moves]
  /// reached, in the order they are redone (D-107).
  void thenTheSaveRedoesTo(List<int> moves) {
    expect(_save.redoStates, _theVeryStatesAfter(moves));
  }

  /// The engine published nothing, neither as it happened nor later.
  void thenNothingWasPublished() {
    expect(_published, isEmpty);
  }

  /// The listener of the `given…` tried every time it was called, and the
  /// engine refused it every time (D-32).
  void thenTheListenerWasRefusedEveryTime() {
    expect(_listenerCalls, greaterThan(0));
    expect(_listenerRefusals, hasLength(_listenerCalls));
  }

  /// The only turn committed by the `when…` is the move on [cell] (D-31).
  void thenTheCommittedTurnIsTheMoveOn(int cell) {
    expect(_committed.map((turn) => turn.move), [_on(cell)]);
  }

  /// The history refused to be created with an [ArgumentError].
  void thenTheHistoryIsRefused() {
    _errorExpected = true;
    expect(_error, isA<ArgumentError>());
  }

  /// Builds the game and its history, runs the steps of the `given…`,
  /// starts listening, then does [action] and lets what it published later
  /// arrive.
  Future<void> _when(
    String name,
    FutureOr<void> Function(_AnyGame game) action, {
    bool createsTheHistory = true,
  }) async {
    _beforeTheFirstWhen(name);
    final game = _game = _build();
    addTearDown(_end);
    if (createsTheHistory) _createTheHistory(game);
    for (final step in _steps) {
      step(game);
    }
    await pumpEventQueue();
    _listenTo(game);
    _stateBefore = game.engine.state;
    try {
      final done = action(game);
      if (done is Future<void>) await done;
    } on Object catch (error) {
      _error = error;
    }
    await pumpEventQueue();
  }

  _AnyGame _build() {
    if (_withChance) {
      if (_victoryWhen != null) {
        throw StateError('givenEveryMoveWins: a game with chance never wins');
      }
      return _Game<FakeSeededState>(
        const FakeSeededRules(labels: SnapshotMother.piecesWithChance),
        _savedWithChance ??
            SavedGame(SnapshotMother.startWithChance(cells: _cells)),
        carryOver: _keepsTheMoves
            ? (restored, current) => restored.keepingMovesOf(current)
            : null,
      );
    }
    return _Game<FakeState>(
      FakeRules(victoryWhen: _victoryWhen, canContinue: _canKeepPlaying),
      _saved ?? SavedGame(SnapshotMother.start(cells: _cells)),
    );
  }

  void _createTheHistory(_AnyGame game) =>
      game.createTheHistory(limit: _limit, allowsRedo: _allowsRedo);

  void _listenTo(_AnyGame game) {
    final engine = game.engine;
    _subscriptions
      ..add(engine.syncEvents.listen(_published.add))
      ..add(engine.events.listen(_published.add))
      ..add(engine.committedTurns.listen(_committed.add));
    if (_listenerTriesTo case final tryTo?) {
      _subscriptions.add(
        engine.syncEvents.listen((_) {
          _listenerCalls++;
          try {
            tryTo(game.history);
          } on StateError catch (error) {
            _listenerRefusals.add(error);
          }
        }),
      );
    }
  }

  Future<void> _end() async {
    for (final subscription in _subscriptions) {
      await subscription.cancel();
    }
    await _game?.close();
    if (_error != null && !_errorExpected) {
      fail('The when… failed and no then… expected it: $_error');
    }
  }

  UndoTestApi _step(String name, _Step step) {
    _beforeTheFirstWhen(name);
    _steps.add(step);
    return this;
  }

  UndoTestApi _listener(String name, void Function(IUndoable) tryTo) {
    _beforeTheGameIsBuilt(name);
    if (_listenerTriesTo != null) {
      throw StateError('$name: a test has one listener that calls the history');
    }
    _listenerTriesTo = tryTo;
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

  _AnyGame get _gameAfterTheWhen => _game ?? fail('No when… built the game');

  _State get _state => _gameAfterTheWhen.engine.state;

  UndoSnapshot<_State> get _save =>
      _saveOfTheWhen ?? _gameAfterTheWhen.history.snapshot();

  _State _after(int move) {
    final reached = _gameAfterTheWhen.reached;
    if (move < 0 || move >= reached.length) {
      fail('The game reached moves 0 to ${reached.length - 1}, not $move');
    }
    return reached[move];
  }

  Matcher _theVeryStatesAfter(List<int> moves) => pairwiseCompare(
    [for (final move in moves) _after(move)],
    (_State expected, _State actual) => identical(actual, expected),
    'the very state after the move',
  );

  static Xorshift32 _generatorOf(_State state) => switch (state) {
    FakeSeededState(:final random) => random,
    _ => fail('The game draws no pieces: givenTheGameDrawsItsPieces'),
  };

  static FakeCoord _at(int cell) => FakeCoord(cell, 0);

  static FakeMove _on(int cell) => FakeMove(_at(cell));
}

/// The engine of a game, its history and the states its moves reached,
/// with the type of state of the game (with chance or not).
final class _Game<S extends _State> {
  _Game(
    GameRules<FakeCoord, FakeCell, FakeMove, S> rules,
    this._saved, {
    this._carryOver,
  }) : engine = GameEngine(rules, _saved.state),
       reached = [
         ...?_saved.undo?.undoStates,
         _saved.state,
         ...?_saved.undo?.redoStates,
       ] {
    _commits = engine.committedTurns.listen((turn) {
      reached.add(turn.after);
      _lastCommitted = turn;
    });
  }

  final GameEngine<FakeCoord, FakeCell, FakeMove, S> engine;
  final SavedGame<S> _saved;
  final S Function(S restored, S current)? _carryOver;

  /// The state of each move: the start, then the one of every move played.
  final List<S> reached;

  late final StreamSubscription<MoveCommand<FakeMove, S>> _commits;
  MoveCommand<FakeMove, S>? _lastCommitted;
  UndoHistory<FakeMove, S>? _history;

  UndoHistory<FakeMove, S> get history =>
      _history ?? fail('The history was not created');

  void createTheHistory({required int? limit, required bool allowsRedo}) {
    _history = UndoHistory(
      engine,
      limit: limit,
      allowsRedo: allowsRedo,
      carryOver: _carryOver,
      from: _saved.undo,
    );
  }

  void undoTheLastCommitted() => _lastTurn.undo(engine);

  void redoTheLastCommitted() => _lastTurn.redo(engine);

  MoveCommand<FakeMove, S> get _lastTurn =>
      _lastCommitted ?? fail('The engine committed no turn');

  Future<void> close() async {
    await _commits.cancel();
    await engine.close();
  }
}
