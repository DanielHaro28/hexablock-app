import 'package:hexa_engine/hexa_engine.dart';
import 'package:hexa_test_support/hexa_test_support.dart';
import 'package:hexa_topologies/hexa_topologies.dart';
import 'package:hexa_variants/hexa_variants.dart';
import 'package:hexa_variants_test_support/hexa_variants_test_support.dart';
import 'package:test/test.dart';

/// Hexa Fit as a test sees it (D-176, ESTRATEGIA-PRUEBAS §5.1).
///
/// A test only says what happens: `given…` changes one piece of a valid
/// level and returns this API so the calls chain, `when…` builds the level
/// and `then…` checks what is visible afterwards. This class drives the
/// [FitLevelBuilder], so a constructor that changes is fixed here and in no
/// test (Martin, cap. 28, p. 252).
///
/// The level starts as E-HF-NIVEL of [FitLevelMother].
final class HexaFitTestApi<C extends Coord> {
  HexaFitTestApi._(
    this._topology, {
    required List<C> figure,
    required Map<String, List<C>> pieces,
    required Map<String, List<C>> solution,
  }) : _figure = List.of(figure),
       _pieces = [
         for (final MapEntry(:key, :value) in pieces.entries) (key, value),
       ],
       _solution = Map.of(solution);

  /// Hexa Fit on hexagons, starting from E-HF-NIVEL.
  static HexaFitTestApi<HexCoord> onHexagons() => HexaFitTestApi._(
    FitLevelMother.topology,
    figure: FitLevelMother.figure,
    pieces: const {'A': FitLevelMother.arc, 'B': FitLevelMother.triangle},
    solution: const {
      'A': FitLevelMother.solutionOfA,
      'B': FitLevelMother.solutionOfB,
    },
  );

  /// Hexa Fit on a grid with two cell types (like triangles ▲ and ▼),
  /// with one domino that covers a figure of two cells (RNF-04, D-25).
  static HexaFitTestApi<FakeCoord> onTwoCellTypes() => HexaFitTestApi._(
    const FakeCheckeredTopology(),
    figure: const [FakeCoord(1, 1), FakeCoord(2, 1)],
    pieces: const {
      'A': [FakeCoord(0, 0), FakeCoord(1, 0)],
    },
    solution: const {
      'A': [FakeCoord(1, 1), FakeCoord(2, 1)],
    },
  );

  final GridTopology<C> _topology;
  final _clock = FakeClock();
  List<C> _figure;
  final List<(String, List<C>)> _pieces;
  final Map<String, List<C>> _solution;
  final Map<String, Set<FitModifier>> _modifiers = {};
  StarThresholds? _thresholds = FitLevelMother.thresholds;
  final String _id = FitLevelMother.id;
  final int _order = 1;

  FitLevel<C>? _level;
  FitLevel<C>? _opened;
  InvalidFitLevel? _rejection;

  Map<String, FitLevel<C>> _catalog = const {};
  GameSession<C, PieceId, FitMove<C>, FitState<C>>? _session;
  SavedGame<FitState<C>>? _saved;
  MoveResult<C, FitState<C>>? _move;
  FitState<C>? _stateBeforeTheMove;
  ArgumentError? _configurationError;
  int _maxPowers = 3;
  final Duration _hourglass = const Duration(seconds: 20);

  /// The family with the catalog as it is now: what a module registers
  /// (D-125).
  HexaFitFactory<C> variant() => HexaFitFactory(
    _catalog,
    _clock,
    maxPowers: _maxPowers,
    hourglassDuration: _hourglass,
  );

  /// The configuration allows [maxPowers] powers a game (RN-POD-10).
  HexaFitTestApi<C> givenThePowerLimit(int maxPowers) {
    _maxPowers = maxPowers;
    return this;
  }

  /// The levels of the cell shape are [levels] (D-125).
  HexaFitTestApi<C> givenTheCatalog(Iterable<FitLevel<C>> levels) {
    _catalog = FitLevelMother.catalog(levels);
    return this;
  }

  /// The catalog files [level] under [key], which is not its id.
  HexaFitTestApi<C> givenTheCatalogFilesALevelUnder(
    String key,
    FitLevel<C> level,
  ) {
    _catalog = {key: level};
    return this;
  }

  /// A game in [state] is being played with the rules of the family.
  HexaFitTestApi<C> givenTheGame(FitState<C> state) {
    _session = _track(GameSession(GameEngine(variant().createRules(), state)));
    return this;
  }

  /// [level] opens in a new game, as the family creates it, with the undo
  /// of Hexa Fit (RN-HF-80).
  HexaFitTestApi<C> givenTheLevelIsOpen(FitLevel<C> level) {
    _catalog = FitLevelMother.catalog([level]);
    _opened = level;
    whenTheLevelOpens(level.id);
    return this;
  }

  /// A game left in [state] was saved (RN-COM-33).
  HexaFitTestApi<C> givenASavedGame(FitState<C> state) {
    _saved = SavedGame(state);
    return this;
  }

  /// [piece] was placed on [anchor] before the test starts.
  HexaFitTestApi<C> givenThePlayerPlaced(PieceId piece, C anchor) =>
      _played(PlaceFitPiece(piece, anchor));

  /// [piece] of the tray was turned by [rotation] before the test starts.
  HexaFitTestApi<C> givenThePlayerRotated(PieceId piece, Rotation rotation) =>
      _played(RotateFitPiece(piece, rotation));

  /// The placed [piece] was taken back to the tray before the test starts.
  HexaFitTestApi<C> givenThePlayerRemoved(PieceId piece) =>
      _played(RemoveFitPiece(piece));

  /// The placed [piece] was taken to [anchor] before the test starts.
  HexaFitTestApi<C> givenThePlayerMoved(PieceId piece, C anchor) =>
      _played(MoveFitPiece(piece, anchor));

  /// The player used the Bee Eye before the test starts (RN-HF-91).
  HexaFitTestApi<C> givenThePlayerUsedTheEye() => _played(FitEye<C>());

  /// The player used the Hourglass before the test starts (RN-HF-92).
  HexaFitTestApi<C> givenThePlayerUsedTheHourglass() =>
      _played(FitHourglass<C>(_playedTimeNow));

  /// The player melted [piece] before the test starts (RN-HF-93).
  HexaFitTestApi<C> givenThePlayerMelted(PieceId piece) =>
      _played(FitMelt<C>(piece));

  /// The player already undid the last turn.
  HexaFitTestApi<C> givenThePlayerUndid() {
    whenThePlayerUndoes();
    return this;
  }

  HexaFitTestApi<C> _played(FitMove<C> move) {
    expect(_game.engine.submit(move), isA<AcceptedMove<C, FitState<C>>>());
    return this;
  }

  /// [time] goes by (RN-HF-52).
  HexaFitTestApi<C> givenTimePasses(Duration time) {
    _clock.advance(time);
    return this;
  }

  /// The player paused the game (RN-COM-32).
  HexaFitTestApi<C> givenTheGameIsPaused() {
    _game.engine.pause();
    return this;
  }

  /// A game left in [state] with [time] already played was saved
  /// (RN-COM-33).
  HexaFitTestApi<C> givenASavedGameWithTime(FitState<C> state, Duration time) {
    _saved = SavedGame(state, activeTime: time);
    return this;
  }

  /// The figure of the level is [cells].
  HexaFitTestApi<C> givenTheFigure(List<C> cells) {
    _figure = cells;
    return this;
  }

  /// The piece [name] has the cells [shape] instead of its own.
  HexaFitTestApi<C> givenTheShapeOf(String name, List<C> shape) {
    final index = _pieces.indexWhere((piece) => piece.$1 == name);
    _pieces[index] = (name, shape);
    return this;
  }

  /// The level has one more piece, [name] with [shape].
  HexaFitTestApi<C> givenAnotherPiece(String name, List<C> shape) {
    _pieces.add((name, shape));
    return this;
  }

  /// The piece [name] carries [modifiers] (RN-HF-14).
  HexaFitTestApi<C> givenTheModifiersOf(
    String name,
    Set<FitModifier> modifiers,
  ) {
    _modifiers[name] = modifiers;
    return this;
  }

  /// The reference solution puts [name] on [cells].
  HexaFitTestApi<C> givenTheSolutionOf(String name, List<C> cells) {
    _solution[name] = cells;
    return this;
  }

  /// The reference solution says nothing about [name].
  HexaFitTestApi<C> givenNoSolutionOf(String name) {
    _solution.remove(name);
    return this;
  }

  /// The thresholds are [moves] and [time].
  HexaFitTestApi<C> givenTheThresholds({
    required int moves,
    required Duration time,
  }) {
    _thresholds = StarThresholds(moves: moves, time: time);
    return this;
  }

  /// The level was never given its star thresholds.
  HexaFitTestApi<C> givenNoThresholds() {
    _thresholds = null;
    return this;
  }

  /// The level is built with its builder.
  void whenTheLevelIsBuilt() {
    final builder = FitLevelBuilder(_topology)..withFigure(_figure);
    builder
      ..withId(_id)
      ..withOrder(_order);
    if (_thresholds case final thresholds?) {
      builder.withStarThresholds(thresholds);
    }
    for (final (name, shape) in _pieces) {
      builder.withPiece(
        name,
        shape,
        FitLevelMother.teal,
        modifiers: _modifiers[name] ?? const {},
      );
    }
    _solution.forEach(builder.withSolution);
    try {
      _level = builder.build();
    } on InvalidFitLevel catch (rejection) {
      _rejection = rejection;
    }
  }

  /// The level [levelId] opens in a new game (D-125).
  void whenTheLevelOpens(String levelId) {
    _session = _track(
      variant().createSession(NewGameOptions(seed: 0, levelId: levelId)),
    );
  }

  /// The saved game continues (RN-COM-34, D-165).
  void whenTheSavedGameContinues() {
    final saved = _saved ?? (throw StateError('no saved game was given'));
    _session = _track(variant().continueSession(saved));
  }

  /// The player places [piece] on [anchor] (RN-HF-30).
  void whenThePlayerPlaces(PieceId piece, C anchor) {
    _stateBeforeTheMove = _state;
    _move = _game.engine.submit(PlaceFitPiece(piece, anchor));
  }

  /// The player turns [piece] of the tray by [rotation] (RN-HF-31).
  void whenThePlayerRotates(PieceId piece, Rotation rotation) {
    _stateBeforeTheMove = _state;
    _move = _game.engine.submit(RotateFitPiece(piece, rotation));
  }

  /// The player takes the placed [piece] back to the tray (RN-HF-32).
  void whenThePlayerRemoves(PieceId piece) {
    _stateBeforeTheMove = _state;
    _move = _game.engine.submit(RemoveFitPiece(piece));
  }

  /// The player takes the placed [piece] to [anchor] (RN-HF-33).
  void whenThePlayerMoves(PieceId piece, C anchor) {
    _stateBeforeTheMove = _state;
    _move = _game.engine.submit(MoveFitPiece(piece, anchor));
  }

  int _acceptedTurns = 0;

  /// The player turns [piece] [times] times by [rotation], one move each.
  void whenThePlayerRotatesRepeatedly(
    PieceId piece,
    Rotation rotation,
    int times,
  ) {
    for (var turn = 0; turn < times; turn++) {
      whenThePlayerRotates(piece, rotation);
      if (_move is AcceptedMove<C, FitState<C>>) _acceptedTurns++;
    }
  }

  /// The player uses the Bee Eye (RN-HF-91).
  void whenThePlayerUsesTheEye() {
    _stateBeforeTheMove = _state;
    _move = _game.engine.submit(FitEye<C>());
  }

  /// The player uses the Hourglass, which the screen builds with the active
  /// time it reads from the clock (RN-HF-92).
  void whenThePlayerUsesTheHourglass() {
    _stateBeforeTheMove = _state;
    _move = _game.engine.submit(FitHourglass<C>(_playedTimeNow));
  }

  /// The player melts the [piece] of the tray (RN-HF-93).
  void whenThePlayerMelts(PieceId piece) {
    _stateBeforeTheMove = _state;
    _move = _game.engine.submit(FitMelt<C>(piece));
  }

  /// The player undoes the last turn (RN-HF-80).
  void whenThePlayerUndoes() => _undo.undo();

  /// The player redoes the last undone turn (RN-HF-80).
  void whenThePlayerRedoes() => _undo.redo();

  /// The game is saved, and the saved game continues and is resumed: what
  /// the player finds when they open the game again (D-107).
  void whenTheGameIsSavedAndContinued() {
    final saved = _game.snapshot();
    _session = _track(variant().continueSession(saved));
    _game.engine.resume();
  }

  /// [time] goes by (RN-HF-52).
  void whenTimePasses(Duration time) => _clock.advance(time);

  /// The player resumes the paused game.
  void whenTheGameIsResumed() => _game.engine.resume();

  /// The factory is built with the catalog as it is now.
  void whenTheVariantIsConfigured() {
    try {
      variant();
    } on ArgumentError catch (error) {
      _configurationError = error;
    }
  }

  GameSession<C, PieceId, FitMove<C>, FitState<C>> get _game =>
      _session ?? (throw StateError('no game was opened'));

  FitState<C> get _state => _game.engine.state;

  /// What the clock of the game reads now, before the Hourglass takes
  /// anything off.
  Duration get _playedTimeNow => _game.timer!.activeTime;

  IUndoable get _undo =>
      _game.undo ?? (throw StateError('the game cannot undo'));

  GameSession<C, PieceId, FitMove<C>, FitState<C>> _track(
    GameSession<C, PieceId, FitMove<C>, FitState<C>> session,
  ) {
    addTearDown(session.engine.close);
    return session;
  }

  /// The game has been played for [time] (RN-HF-52).
  void thenTheActiveTimeIs(Duration time) =>
      expect(_game.timer?.activeTime, time);

  /// The stars of the game as it is now are the ones of completing it, of
  /// the moves if [moves] and of the time if [time] (RN-HF-62).
  void thenTheStarsAre({required bool moves, required bool time}) => expect(
    FitAttempt.of(_state, activeTime: _playedTimeNow).stars.earned,
    [true, moves, time],
  );

  /// The attempt as the victory sheet shows it and the progress keeps it:
  /// [moves] moves in [time], with [stars] stars (RN-HF-62, RN-HF-92).
  void thenTheAttemptIs({
    required int moves,
    required Duration time,
    required int stars,
  }) {
    final attempt = FitAttempt.of(_state, activeTime: _playedTimeNow);
    expect(attempt.moves, moves);
    expect(attempt.time, time);
    expect(attempt.stars.count, stars);
  }

  /// Read without a measured active time, the attempt has no time and does
  /// not earn the time star: it never counts a zero (T-39). It still earns
  /// the one of the moves if [moves].
  void thenTheAttemptWithoutATimeEarns({required bool moves}) {
    final attempt = FitAttempt.of(_state, activeTime: null);
    expect(attempt.time, isNull);
    expect(attempt.stars.earned, [true, moves, false]);
  }

  /// The time the player is credited with, with the Hourglass taken off
  /// (RN-HF-92).
  void thenThePlayedTimeIs(Duration time) =>
      expect(_state.playedTime(_playedTimeNow), time);

  /// The game has used [powers] powers (RN-POD-16).
  void thenThePowersUsedAre(int powers) =>
      expect(_game.powers!.powersUsed(_state), powers);

  /// The Bee Eye marks exactly [pieces] (RN-HF-91).
  void thenTheEyeMarks(Set<PieceId> pieces) {
    expect(_move, isA<AcceptedMove<C, FitState<C>>>());
    expect(_state.eye?.marked, pieces);
  }

  /// The Bee Eye answers [verdict] (RN-HF-91).
  void thenTheEyeSays(FitEyeVerdict verdict) {
    expect(_move, isA<AcceptedMove<C, FitState<C>>>());
    expect(_state.eye?.verdict, verdict);
  }

  /// No answer of the Bee Eye is on the screen.
  void thenTheEyeSaysNothing() => expect(_state.eye, isNull);

  /// The powers of the game are [ids], and Hexa Fit has no rescue
  /// (RN-POD-23).
  void thenThePowersAre(List<String> ids) {
    final powers = _game.powers!;
    expect([for (final power in powers.availablePowers(_state)) power.id], ids);
    expect(powers.rescuePowers(_state), isEmpty);
  }

  /// The power [id] changes the board, or not (RN-POD-03).
  void thenThePowerChangesTheBoard(String id, {required bool does}) {
    final power = _game.powers!
        .availablePowers(_state)
        .singleWhere((power) => power.id == id);
    expect(power.changesBoard, does);
  }

  /// The game shows [state].
  void thenTheGameIs(FitState<C> state) => expect(_state, state);

  /// The pieces in the tray are [pieces], in that order.
  void thenTheTrayHas(List<PieceId> pieces) => expect(_state.tray, pieces);

  /// The attempt has [moves] moves (RN-HF-61).
  void thenTheMovesAre(int moves) => expect(_state.moves, moves);

  /// [piece] covers exactly [cells].
  void thenThePieceCovers(PieceId piece, Set<C> cells) {
    expect(_move, isA<AcceptedMove<C, FitState<C>>>());
    expect({
      for (final MapEntry(:key, :value) in _state.board.contents.entries)
        if (value == piece) key,
    }, cells);
  }

  /// [times] of the repeated turns were accepted.
  void thenTheTurnsAcceptedAre(int times) => expect(_acceptedTurns, times);

  /// The move was accepted and [piece] now has exactly the cells [cells].
  void thenThePieceIsTurnedTo(PieceId piece, Set<C> cells) {
    expect(_move, isA<AcceptedMove<C, FitState<C>>>());
    expect(_state.shapes[piece.value].cells, cells);
  }

  /// [piece] has the cells [cells], whatever came before.
  void thenThePieceHasTheOrientation(PieceId piece, Set<C> cells) =>
      expect(_state.shapes[piece.value].cells, cells);

  /// [piece] covers exactly [cells], whether or not the last move was
  /// accepted.
  void thenThePieceIsOn(PieceId piece, Set<C> cells) {
    expect({
      for (final MapEntry(:key, :value) in _state.board.contents.entries)
        if (value == piece) key,
    }, cells);
  }

  /// The turn reported [event] to the screen, the sound and the analytics.
  void thenTheTurnReports(FitEvent<C> event) {
    final move = _move;
    expect(move, isA<AcceptedMove<C, FitState<C>>>());
    expect(move!.events, contains(event));
  }

  /// The move was accepted and none of [cells] is covered.
  void thenTheCellsAreEmpty(Set<C> cells) {
    expect(_move, isA<AcceptedMove<C, FitState<C>>>());
    expect(cells.where((cell) => _state.board.cell(cell) != null), isEmpty);
  }

  /// The move was rejected and nothing changed (RN-COM-21).
  void thenTheMoveIsRejected() {
    expect(_move, isA<RejectedMove<C, FitState<C>>>());
    expect(_state, _stateBeforeTheMove);
  }

  /// The game is the start of the level that opened, with [moves] moves:
  /// undoing never gives the moves back (RN-HF-61).
  void thenTheGameIsAtTheStartWithMoves(int moves) {
    final level = _opened ?? (throw StateError('no level was opened'));
    expect(_state, FitState.start(level).copyWith(moves: moves));
  }

  /// A turn can be undone.
  void thenATurnCanBeUndone() => expect(_undo.canUndo, isTrue);

  /// Nothing can be undone.
  void thenNothingCanBeUndone() => expect(_undo.canUndo, isFalse);

  /// A turn can be redone.
  void thenATurnCanBeRedone() => expect(_undo.canRedo, isTrue);

  /// Nothing can be redone (RN-HF-82).
  void thenNothingCanBeRedone() => expect(_undo.canRedo, isFalse);

  /// [steps] turns can be undone, which the badge of the button counts
  /// (DIS-16).
  void thenTheUndoStepsAre(int steps) => expect(_undo.undoSteps, steps);

  /// The figure is covered and the game is won (RN-HF-50).
  void thenTheGameIsWon() => expect(_game.engine.phase, isA<VictoryPhase>());

  /// The game is still being played.
  void thenTheGameGoesOn() => expect(_game.engine.phase, isA<PlayingPhase>());

  /// No piece of the tray fits anywhere.
  void thenThereIsNoValidMove() =>
      expect(variant().createRules().validMoves(_state), isEmpty);

  /// The catalog was refused: a programming error.
  void thenTheConfigurationIsRejected() =>
      expect(_configurationError, isArgumentError);

  /// The level was built, with a figure of [cells] cells and no piece on
  /// it.
  void thenTheLevelHasAnEmptyFigureOf(int cells) {
    expect(_rejection, isNull);
    expect(_level!.figure.cells, hasLength(cells));
    expect(_level!.figure.contents, isEmpty);
  }

  /// The pieces of the level are called [names], in that order.
  void thenThePiecesAre(List<String> names) {
    expect([for (final piece in _level!.pieces) piece.name], names);
  }

  /// The piece [name] of the level has the cells [cells].
  void thenThePieceHasTheCells(String name, Set<C> cells) {
    final piece = _level!.pieces.singleWhere((piece) => piece.name == name);
    expect(piece.shape.cells, cells);
  }

  /// The level keeps the thresholds [moves] and [time].
  void thenTheThresholdsAre({required int moves, required Duration time}) {
    expect(_level!.thresholds, StarThresholds(moves: moves, time: time));
  }

  /// The level was rejected because of [problem].
  void thenTheLevelIsRejectedFor(FitLevelProblem problem) {
    expect(_level, isNull);
    expect(_rejection?.problem, problem);
  }
}
