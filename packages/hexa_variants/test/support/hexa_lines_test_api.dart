import 'package:hexa_engine/hexa_engine.dart';
import 'package:hexa_test_support/hexa_test_support.dart';
import 'package:hexa_topologies/hexa_topologies.dart';
import 'package:hexa_variants/hexa_variants.dart';
import 'package:hexa_variants_test_support/hexa_variants_test_support.dart';
import 'package:test/test.dart';

/// Hexa Lines as a test sees it (D-176, ESTRATEGIA-PRUEBAS §5.1): its
/// configuration, its rules and its games.
///
/// A test only says what happens: `given…` sets the game up and returns this
/// API so the calls chain, `when…` plays a turn, checks a move or starts a
/// game, and `then…` checks what is visible afterwards: the state, the
/// events and the outcome. This class builds the factory, the rules and the
/// engine, so a constructor that changes is fixed here and in no test
/// (Martin, cap. 28, p. 252).
///
/// The game is the one of the configuration (D-132): the board of RN-HL-10,
/// the catalog of RN-HL-23 and the scoring of RN-HL-61 and 63, unless a
/// `given…` changes them. A turn is played by the rules (`whenThePlayer…`)
/// or by the engine on top of them (`whenTheEngine…`), which adds its own
/// events (RN-HL §11). An engine or a session is closed when the test ends.
final class HexaLinesTestApi<C extends Coord> {
  HexaLinesTestApi._(this._topology, this._board, this._catalog);

  /// Hexa Lines on hexagons, the cell shape of every example of
  /// 02-RN-HEXA-LINES.
  static HexaLinesTestApi<HexCoord> onHexagons() => HexaLinesTestApi._(
    LinesPieceMother.topology,
    LinesStateMother.board,
    LinesPieceMother.catalog,
  );

  /// Hexa Lines on a 4 × 4 board with two cell types (like triangles ▲ and
  /// ▼), whose catalog is a mono and a domino (RNF-04, D-25).
  static HexaLinesTestApi<FakeCoord> onTwoCellTypes() => HexaLinesTestApi._(
    LinesPieceMother.twoCellTypes,
    LinesStateMother.twoCellTypesBoard,
    LinesPieceMother.twoCellTypesCatalog,
  );

  /// The points per cell of a cleared line in the configuration (RN-HL-61,
  /// D-09).
  static const _defaultPointsPerLineCell = 5;

  /// The largest streak multiplier in the configuration (RN-HL-63, D-09).
  static const _maxStreakMultiplier = 3;

  final GridTopology<C> _topology;
  ShapeSpec _board;
  final List<LinesFamily<C>> _catalog;
  int _maxPowers = 0;
  LinesModifiers? _modifiers;
  int _pointsPerLineCell = _defaultPointsPerLineCell;
  List<LinesPiece<C>>? _nextTray;

  LinesState<C>? _given;
  GameSession<C, PieceColor, LinesMove<C>, LinesState<C>>? _session;

  TurnResult<C, LinesState<C>>? _turn;
  MoveResult<C, LinesState<C>>? _move;
  RejectionReason? _reason;
  List<PlacePiece<C>>? _validMoves;
  LinesState<C>? _started;
  LinesState<C>? _other;
  Object? _configurationError;

  /// The family as this API configures it: what the contract of D-116 is
  /// checked on.
  HexaLinesFactory<C> variant() => HexaLinesFactory(
    _topology,
    LinesConfig(
      board: _board,
      catalog: _catalog,
      modifiers: _modifiers,
      scoring: LinesScoringConfig(
        pointsPerLineCell: _pointsPerLineCell,
        maxStreakMultiplier: _maxStreakMultiplier,
      ),
    ),
    maxPowers: _maxPowers,
  );

  HexaLinesTestApi<C> givenTheModifiers(LinesModifiers modifiers) {
    _beforeTheGameStarts('givenTheModifiers');
    _modifiers = modifiers;
    return this;
  }

  void thenTheModifiersAre({
    Set<C> flowers = const {},
    Set<C> wax = const {},
    Set<C> ice = const {},
  }) {
    expect(_after.flowers, flowers);
    expect(_after.wax, wax);
    expect(_after.ice, ice);
  }

  void thenTheModifierChangesAre(List<(LinesModifier, C, bool)> changes) {
    expect(
      _events.whereType<LinesModifierChanged<C>>().map(
        (event) => (event.modifier, event.cell, event.appeared),
      ),
      changes,
    );
  }

  HexaLinesTestApi<C> givenThePowerLimit(int maxPowers) {
    _beforeTheGameStarts('givenThePowerLimit');
    _maxPowers = maxPowers;
    return this;
  }

  /// The configuration gives the board [shape] instead of that of
  /// RN-HL-10 (RNF-11).
  HexaLinesTestApi<C> givenTheBoard(ShapeSpec shape) {
    _beforeTheGameStarts('givenTheBoard');
    _board = shape;
    return this;
  }

  /// The configuration gives [points] per cell of a cleared line instead
  /// of 5 (RNF-11).
  HexaLinesTestApi<C> givenPointsPerLineCell(int points) {
    _beforeTheGameStarts('givenPointsPerLineCell');
    _pointsPerLineCell = points;
    return this;
  }

  /// The game is [state] (one of `LinesStateMother`).
  HexaLinesTestApi<C> givenTheGame(LinesState<C> state) {
    _given = state;
    return this;
  }

  /// The next tray the rules draw is [tray], whatever the generator: a
  /// stub source (D-56), so a test does not search for a seed.
  HexaLinesTestApi<C> givenTheNextTrayIs(List<LinesPiece<C>> tray) {
    _beforeTheGameStarts('givenTheNextTrayIs');
    _nextTray = tray;
    return this;
  }

  /// The turn must draw no tray: a draw fails the test (section 12).
  HexaLinesTestApi<C> givenNoTrayIsDrawn() => givenTheNextTrayIs(const []);

  /// A new game started with [seed] is under way.
  HexaLinesTestApi<C> givenANewGame({int seed = 42}) {
    final session = _track(variant().createSession(NewGameOptions(seed: seed)));
    _session = session;
    _given = session.engine.state;
    return this;
  }

  /// The engine already played the piece of [slot] on [at].
  HexaLinesTestApi<C> givenTheEngineHasPlayed(int slot, {required C at}) {
    _engine.submit(PlacePiece(slot, at));
    return this;
  }

  /// The configuration is read, as when the variant is registered.
  void whenTheVariantIsConfigured() {
    try {
      variant();
    } on ArgumentError catch (error) {
      _configurationError = error;
    }
  }

  /// A new game starts with [seed] (RN-HL-10, 11, 20).
  void whenANewGameStarts({int seed = 42}) {
    final session = _track(variant().createSession(NewGameOptions(seed: seed)));
    _session = session;
    _started = session.engine.state;
  }

  /// Two new games start with the same [seed] (RN-COM-41).
  void whenTwoGamesStartWithTheSeed(int seed) {
    whenANewGameStarts(seed: seed);
    _other = _track(variant().createSession(NewGameOptions(seed: seed)))
        .engine
        .state;
  }

  /// The rules play the turn of the piece of [slot] on [at].
  void whenThePlayerPlaces(int slot, {required C at}) {
    _turn = _rules.playTurn(_game, PlacePiece(slot, at));
  }

  /// The rules play [moves] in order, twice from the same game
  /// (RN-COM-41).
  void whenTheSameTurnsArePlayedTwice(List<PlacePiece<C>> moves) {
    LinesState<C> playOut() {
      var state = _game;
      for (final move in moves) {
        state = switch (_rules.playTurn(state, move)) {
          PlayedTurn(:final state) => state,
          RejectedTurn(:final reason) => fail('$move was rejected: $reason'),
        };
      }
      return state;
    }

    _started = playOut();
    _other = playOut();
  }

  /// The screen asks whether the piece of [slot] fits on [at], without
  /// playing it.
  void whenThePlayerChecks(int slot, {required C at}) {
    _reason = _rules.rejectionOf(_game, PlacePiece(slot, at));
  }

  /// The rules list every move the tray allows.
  void whenTheValidMovesAreListed() {
    _validMoves = _rules.validMoves(_game).toList();
  }

  /// The engine plays the turn of the piece of [slot] on [at].
  void whenTheEnginePlays(int slot, {required C at}) {
    _move = _engine.submit(PlacePiece(slot, at));
  }

  HexaLinesTestApi<C> givenTheGameIsInRescue() {
    final rules = _rules;
    final engine =
        GameEngine<C, PieceColor, LinesMove<C>, LinesState<C>>.paused(
          rules,
          _game,
          inRescue: true,
          powers: rules,
        );
    engine.resume();
    _session = _track(GameSession(engine));
    return this;
  }

  void whenTheEngineUsesBomb(C cell) {
    _move = _engine.submit(LinesBomb(cell));
  }

  void whenTheEngineUsesDrop() {
    _move = _engine.submit(LinesDrop<C>());
  }

  HexaLinesTestApi<C> givenTheEngineHasUsedDrop() {
    final result = _engine.submit(LinesDrop<C>());
    expect(result, isA<AcceptedMove<C, LinesState<C>>>());
    return this;
  }

  void whenTheEngineUsesNewTray() {
    _move = _engine.submit(LinesNewTray<C>());
  }

  void thenTheEngineRejectedThePower({required int uses}) {
    expect(_move, isA<RejectedMove<C, LinesState<C>>>());
    expect(_engine.state.powersUsed, uses);
  }

  void thenTheGameIsInRescue() {
    expect(_engine.phase, const RescuePhase());
  }

  void thenTheGameIsPlaying() {
    expect(_engine.phase, const PlayingPhase());
  }

  void thenTheTrayHasPieces(int count) {
    expect(_after.tray.nonNulls, hasLength(count));
  }

  void thenTheLastPieceIsAMono() {
    expect(_after.tray.last?.shape.cells, hasLength(1));
  }

  /// Reading the configuration failed.
  void thenTheConfigurationIsRejected() {
    expect(_configurationError, isArgumentError);
  }

  /// The piece fits there (RN-HL-31).
  void thenTheMoveFits() {
    expect(_reason, isNull);
  }

  /// The piece does not fit there (RN-HL-30, 31).
  void thenTheMoveDoesNotFit() {
    expect(_reason, const InvalidMove());
  }

  /// The rules rejected the move.
  void thenTheMoveIsRejected() {
    expect(_turn, isA<RejectedTurn<C, LinesState<C>>>());
  }

  /// The game is exactly the one before the move (RN-HL-32).
  void thenNothingChanged() {
    expect(_turn?.state, same(_given));
  }

  /// The engine played the move.
  void thenTheMoveIsAccepted() {
    expect(_move, isA<AcceptedMove<C, LinesState<C>>>());
  }

  /// The engine rejected the move because the game is over (RN-COM-24).
  void thenTheMoveIsRejectedBecauseTheGameIsOver() {
    expect(
      _move,
      isA<RejectedMove<C, LinesState<C>>>().having(
        (rejected) => rejected.reason,
        'reason',
        isA<NotAcceptingMoves>(),
      ),
    );
  }

  /// The board has [count] cells in all.
  void thenTheBoardHasCells(int count) {
    expect(_after.board.cells, hasLength(count));
  }

  /// No cell of the board is occupied.
  void thenTheBoardIsEmpty() {
    expect(_after.board.contents, isEmpty);
  }

  /// [count] cells of the board are empty.
  void thenTheNumberOfEmptyCellsIs(int count) {
    expect(_after.board.emptyCells, hasLength(count));
  }

  /// The empty cells of the board are [cells].
  void thenTheEmptyCellsAre(Set<C> cells) {
    expect(_after.board.emptyCells.toSet(), cells);
  }

  /// [count] cells of the board are occupied.
  void thenTheNumberOfOccupiedCellsIs(int count) {
    expect(_after.board.contents, hasLength(count));
  }

  /// The occupied cells of the board are [cells], in the board's order.
  void thenTheOccupiedCellsAre(List<C> cells) {
    expect(_after.board.contents.keys, cells);
  }

  /// Every cell of [cells] has [color] (RN-HL-32).
  void thenTheCellsHave(List<C> cells, PieceColor color) {
    for (final cell in cells) {
      expect(_after.board.cell(cell), color, reason: '$cell');
    }
  }

  /// The score is [score].
  void thenTheScoreIs(int score) {
    expect(_after.score, score);
  }

  /// The streak `k` is [streak] (RN-HL-63).
  void thenTheStreakIs(int streak) {
    expect(_after.streak, streak);
  }

  /// The game records [seed] as the one it started with (RN-COM-45).
  void thenTheSeedIs(int seed) {
    expect(_after.seed, seed);
  }

  /// The tray is [tray], slot by slot.
  void thenTheTrayIs(List<LinesPiece<C>?> tray) {
    expect(_after.tray, tray);
  }

  /// Every slot of the tray has a piece.
  void thenTheTrayIsFull() {
    expect(_after.tray, everyElement(isNotNull));
  }

  /// Only the tray [slot] was emptied; the other pieces kept their slot
  /// (D-133).
  void thenOnlyTheSlotIsEmptied(int slot) {
    final before = _game.tray;
    expect(_after.tray, [
      for (var i = 0; i < before.length; i++) i == slot ? null : before[i],
    ]);
  }

  /// The generator of the game is [random].
  void thenTheGeneratorIs(Xorshift32 random) {
    expect(_after.random, random);
  }

  /// The generator and the seed are those before the turn.
  void thenTheGeneratorAndTheSeedAreKept() {
    expect(_after.random, _game.random);
    expect(_after.seed, _game.seed);
  }

  /// The generator moved on from the one before the turn.
  void thenTheGeneratorMoved() {
    expect(_after.random, isNot(_game.random));
  }

  /// The tray is the next 3 pieces of the generator before the turn, the
  /// generator is the one after them, and the turn announces it last
  /// (RN-HL-21).
  ///
  /// The pieces expected come from the source itself: this checks that the
  /// rules draw from the game's generator, not which pieces come out. Those
  /// are checked with values computed outside the code in
  /// `lines_piece_source_test.dart` (RN-HL-24).
  void thenANewTrayIsDrawnFromTheGenerator() {
    final (tray, after) = drawTray(
      LinesPieceSource(_topology, _catalog),
      _game.random,
      LinesState.traySize,
    );
    expect(_after.tray, tray);
    expect(_after.random, after);
    expect(_events.last, TrayRefilled<C>(tray));
  }

  /// The turn drew no new tray.
  void thenNoTrayIsDrawn() {
    expect(_events.whereType<TrayRefilled<C>>(), isEmpty);
  }

  /// The turn published exactly [events], in order (RN-HL §11).
  void thenTheEventsAre(List<GameEvent<C>> events) {
    expect(_events, events);
  }

  /// The turn published events of exactly these [kinds], in order
  /// (RN-HL §11).
  void thenTheEventKindsAre(List<Type> kinds) {
    expect(_events.map((event) => event.runtimeType), kinds);
  }

  /// The turn cleared exactly [lines], in any order.
  void thenTheClearedLinesAre(List<List<C>> lines) {
    expect(_cleared.lines, unorderedEquals(lines));
  }

  /// The turn emptied [count] cells, each one once (RN-HL-42).
  void thenTheNumberOfClearedCellsIs(int count) {
    expect(_cleared.clearedCells, hasLength(count));
  }

  /// The game goes on.
  void thenTheGameGoesOn() {
    expect(_outcome, const Ongoing());
  }

  /// The game is lost: no piece of the tray fits (RN-HL-50, 51).
  void thenTheGameIsLost() {
    expect(_outcome, const Defeat());
  }

  /// The last thing the engine published is the end of the game
  /// (RN-HL §11).
  void thenTheEndOfTheGameIsPublishedLast() {
    expect(
      _events.last,
      PhaseChanged<C>(const ResolvingPhase(), const GameOverPhase()),
    );
  }

  /// The engine is in the game over phase.
  void thenTheGameIsOver() {
    expect(_engine.phase, const GameOverPhase());
  }

  /// The rules list exactly [moves], in order (RN-HL-30).
  void thenTheValidMovesAre(List<PlacePiece<C>> moves) {
    expect(_validMoves, moves);
  }

  /// The rules list no move.
  void thenThereIsNoValidMove() {
    expect(_validMoves, isEmpty);
  }

  /// The game can be neither undone nor timed (RN-HL-80).
  void thenThereIsNoUndoAndNoTimer() {
    expect(_session?.undo, isNull);
    expect(_session?.timer, isNull);
  }

  /// The two games played or started are the same (RN-COM-41).
  void thenBothGamesAreTheSame() {
    expect(_other, isNotNull);
    expect(_other, _after);
  }

  /// Fails if the game was already built, so a `given…` that would change
  /// nothing does not let a test pass by mistake.
  void _beforeTheGameStarts(String step) {
    if (_session != null) {
      throw StateError('Call $step before the game starts');
    }
  }

  /// The game a turn is played on.
  LinesState<C> get _game =>
      _given ?? (throw StateError('Call givenTheGame first'));

  /// The rules as the factory wires them, or with the stub source of
  /// [givenTheNextTrayIs] and the scoring of RN-HL-60 to 64.
  HexaLinesRules<C> get _rules {
    final nextTray = _nextTray;
    if (nextTray == null) return variant().createRules();
    return HexaLinesRules(
      LinesScoring<C>(
        StreakMultiplier<C>(
          LineBonus<C>(_pointsPerLineCell),
          maxMultiplier: _maxStreakMultiplier,
        ),
        flowerPoints: _modifiers?.flowerPoints ?? 0,
      ),
      StubPieceSource(_game.random, nextTray),
      _catalog.first.color,
      _maxPowers,
      modifiers: _modifiers,
    );
  }

  /// The engine of the new game, or one built on the given game.
  GameEngine<C, PieceColor, LinesMove<C>, LinesState<C>> get _engine {
    if (_session case final session?) return session.engine;
    final rules = _rules;
    final engine = GameEngine(rules, _game, powers: rules);
    _session = _track(GameSession(engine));
    return engine;
  }

  GameSession<C, PieceColor, LinesMove<C>, LinesState<C>> _track(
    GameSession<C, PieceColor, LinesMove<C>, LinesState<C>> session,
  ) {
    addTearDown(session.engine.close);
    return session;
  }

  /// The game after the `when…`; fails the test if the move was rejected.
  LinesState<C> get _after {
    if (_started case final started?) return started;
    return switch ((_turn, _move)) {
      (PlayedTurn(:final state), _) => state,
      (RejectedTurn(:final reason), _) => fail(
        'The move was rejected: $reason',
      ),
      (_, AcceptedMove(:final state)) => state,
      (_, RejectedMove(:final reason)) => fail(
        'The move was rejected: $reason',
      ),
      _ => fail('No turn was played'),
    };
  }

  /// What the turn published; fails the test if the move was rejected.
  List<GameEvent<C>> get _events => switch ((_turn, _move)) {
    (PlayedTurn(:final events), _) => events,
    (_, AcceptedMove(:final events)) => events,
    _ => fail('No turn was played'),
  };

  /// How the turn left the game; fails the test if it was rejected.
  GameOutcome get _outcome => switch ((_turn, _move)) {
    (PlayedTurn(:final outcome), _) => outcome,
    (_, AcceptedMove(:final outcome)) => outcome,
    _ => fail('No turn was played'),
  };

  /// The only lines cleared by the turn.
  LinesCleared<C> get _cleared => _events.whereType<LinesCleared<C>>().single;
}
