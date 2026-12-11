import 'package:hexa_engine/hexa_engine.dart';
import 'package:hexa_test_support/hexa_test_support.dart';
import 'package:hexa_topologies/hexa_topologies.dart';
import 'package:hexa_variants/hexa_variants.dart';
import 'package:hexa_variants_test_support/hexa_variants_test_support.dart';
import 'package:test/test.dart';

/// Hexa Merge as a test sees it (D-176, ESTRATEGIA-PRUEBAS §5.1): its
/// configuration, its rules and its games.
///
/// A test only says what happens: `given…` sets the game up and returns this
/// API so the calls chain, `when…` plays or checks a slide or starts a game,
/// and `then…` checks what is visible afterwards: the tiles, the new tile,
/// the events and the outcome. This class builds the factory and the rules,
/// so a constructor that changes is fixed here and in no test (Martin,
/// cap. 28, p. 252).
///
/// The tiles are read and written by their values, cell by cell, as the
/// examples of 02-RN-HEXA-MERGE write them. Those examples leave out the new
/// tile of the turn (RN-HM §13), and so does [thenTheTilesAre]; the new
/// tile has its own `then…`.
final class HexaMergeTestApi<C extends Coord> {
  HexaMergeTestApi._(this._topology, this._board);

  /// Hexa Merge on hexagons, the cell shape of every example of
  /// 02-RN-HEXA-MERGE, with the board of RN-HM-10.
  static HexaMergeTestApi<HexCoord> onHexagons() =>
      HexaMergeTestApi._(MergeStateMother.topology, MergeStateMother.board);

  /// Hexa Merge on a 4 × 4 board of squares, another cell shape (RNF-04,
  /// D-25).
  static HexaMergeTestApi<FakeCoord> onSquares() =>
      HexaMergeTestApi._(const FakeTopology(), MergeStateMother.squares);

  final GridTopology<C> _topology;
  ShapeSpec _board;
  int _percentOfFours = 10;
  int _target = 2048;
  MergeModifiers? _modifiers;
  int _powerLimit = 0;

  MergeState<C>? _given;
  GameSession<C, Tile, MergeMove<C>, MergeState<C>>? _session;
  MoveResult<C, MergeState<C>>? _move;
  MoveResult<C, MergeState<C>>? _firstMove;

  TurnResult<C, MergeState<C>>? _turn;
  RejectionReason? _reason;
  List<MergeMove<C>>? _validMoves;
  List<PowerSpec>? _rescuePowers;
  List<PowerSpec>? _powers;
  MergeMove<C>? _builtMove;
  MergeState<C>? _started;
  MergeState<C>? _other;
  Object? _configurationError;

  /// The family as this API configures it: what the contract of D-116 is
  /// checked on.
  HexaMergeFactory<C> variant() => HexaMergeFactory(
    _topology,
    MergeConfig(
      board: _board,
      percentOfFours: _percentOfFours,
      target: _target,
      modifiers: _modifiers,
    ),
    powerLimit: _powerLimit,
  );

  /// The configuration gives the board [shape] instead of that of
  /// RN-HM-10 (RNF-11).
  HexaMergeTestApi<C> givenTheBoard(ShapeSpec shape) {
    _board = shape;
    return this;
  }

  /// The configuration gives a new 4 with [percent] % chance instead of 10
  /// (RN-HM-21, RNF-11).
  HexaMergeTestApi<C> givenTheChanceOfAFour(int percent) {
    _percentOfFours = percent;
    return this;
  }

  /// The configuration gives the target tile [value] instead of 2048
  /// (RN-HM-50, RNF-11).
  /// The game plays with [modifiers] (RN-HM-100), those of
  /// [MergeStateMother.modifiers] by default.
  HexaMergeTestApi<C> givenTheModifiers([MergeModifiers? modifiers]) {
    _modifiers = modifiers ?? MergeStateMother.modifiers();
    return this;
  }

  /// The games may use up to [limit] powers (RN-POD-10, 3 by default);
  /// without this call a game has none.
  HexaMergeTestApi<C> givenThePowers([int limit = 3]) {
    _powerLimit = limit;
    return this;
  }

  HexaMergeTestApi<C> givenTheTarget(int value) {
    _target = value;
    return this;
  }

  /// The player won and chose to keep playing (RN-HM-51).
  HexaMergeTestApi<C> givenThePlayerKeptPlaying() {
    _engine.continuePlaying();
    return this;
  }

  /// The game is [state] (one of `MergeStateMother`).
  HexaMergeTestApi<C> givenTheGame(MergeState<C> state) {
    _given = state;
    return this;
  }

  /// A new game started with [seed] is the game.
  HexaMergeTestApi<C> givenANewGame({int seed = 42}) {
    _given = _newGame(seed);
    return this;
  }

  /// [state] is being played: a session of the factory that continues it
  /// and is resumed (RN-COM-34), so the engine and its undo play on it.
  HexaMergeTestApi<C> givenTheGameIsUnderway(MergeState<C> state) {
    _given = state;
    final session = variant().continueSession(SavedGame(state));
    addTearDown(session.engine.close);
    session.engine.resume();
    _session = session;
    return this;
  }

  /// The engine already slid towards [direction].
  HexaMergeTestApi<C> givenTheEngineHasSlid(Direction direction) {
    final move = _engine.submit(Slide(direction));
    if (move is! AcceptedMove<C, MergeState<C>>) fail('$direction: $move');
    return this;
  }

  /// The engine already played the power [move].
  HexaMergeTestApi<C> givenTheEngineHasUsed(MergeMove<C> move) {
    final result = _engine.submit(move);
    if (result is! AcceptedMove<C, MergeState<C>>) fail('$move: $result');
    return this;
  }

  /// The player already undid the last slide.
  HexaMergeTestApi<C> givenThePlayerHasUndone() {
    _undo.undo();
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

  /// A new game starts with [seed] (RN-HM-11, RN-COM-41).
  void whenANewGameStarts({int seed = 42}) {
    final session = variant().createSession(NewGameOptions(seed: seed));
    addTearDown(session.engine.close);
    _session = session;
    _started = session.engine.state;
  }

  /// The engine slides towards [direction].
  void whenTheEngineSlides(Direction direction) {
    _move = _engine.submit(Slide(direction));
  }

  /// The rules play the turn of the power [move] (RN-HM-90 to 93).
  void whenThePlayerUses(MergeMove<C> move) {
    _turn = _rules.playTurn(_game, move);
  }

  /// The engine plays the power [move], as in a rescue (RN-POD-21).
  void whenTheEngineUses(MergeMove<C> move) {
    _move = _engine.submit(move);
  }

  /// The screen asks whether the power [move] is a move, without playing
  /// it (RN-POD-04, 10).
  void whenThePlayerChecksThePower(MergeMove<C> move) {
    _reason = _rules.rejectionOf(_game, move);
  }

  /// The move of the power [powerId] is built from what the player tapped,
  /// [target] (RN-POD-41).
  void whenThePowerMoveIsBuilt(String powerId, Object? target) {
    _builtMove = MergePowers.moveOf<C>(powerId, target);
  }

  /// The rules list the powers of the bar (RN-POD-40).
  void whenThePowersAreListed() {
    _powers = _rules.availablePowers(_game);
  }

  /// The rules list the powers that can rescue the game (RN-POD-20).
  void whenTheRescuePowersAreListed() {
    _rescuePowers = _rules.rescuePowers(_game);
  }

  /// The player undoes the last slide (RN-HM-80).
  void whenThePlayerUndoes() {
    _undo.undo();
  }

  /// The player chooses to keep playing after the victory (RN-HM-51).
  void whenThePlayerKeepsPlaying() {
    _engine.continuePlaying();
  }

  /// The engine slides towards [direction], the player undoes it and the
  /// engine slides the same way again (RN-HM-82).
  void whenThePlayerSlidesUndoesAndSlidesAgain(Direction direction) {
    _firstMove = _engine.submit(Slide(direction));
    _undo.undo();
    _move = _engine.submit(Slide(direction));
  }

  /// Two new games start with the same [seed] (RN-COM-41).
  void whenTwoGamesStartWithTheSeed(int seed) {
    _started = _newGame(seed);
    _other = _newGame(seed);
  }

  /// The rules play the turn of sliding towards [direction].
  void whenThePlayerSlides(Direction direction) {
    _turn = _rules.playTurn(_game, Slide(direction));
  }

  /// The rules play the slides towards [directions] in order, twice from
  /// the same game (RN-HM-22, RN-COM-41).
  void whenTheSameSlidesArePlayedTwice(List<Direction> directions) {
    MergeState<C> playOut() {
      var state = _game;
      for (final direction in directions) {
        state = switch (_rules.playTurn(state, Slide(direction))) {
          PlayedTurn(:final state) => state,
          RejectedTurn(:final reason) => fail('$direction: $reason'),
        };
      }
      return state;
    }

    _started = playOut();
    _other = playOut();
  }

  /// The screen asks whether sliding towards [direction] is a move, without
  /// playing it.
  /// The player slides towards [directions] in a game with the modifiers
  /// and in the same game without them (RN-MOD-03).
  void whenTheSlidesArePlayedWithAndWithoutModifiers(
    List<Direction> directions,
  ) {
    MergeState<C> playOut(HexaMergeRules<C> rules) {
      var state = _game;
      for (final direction in directions) {
        state = switch (rules.playTurn(state, Slide(direction))) {
          PlayedTurn(:final state) => state,
          RejectedTurn(:final reason) => fail('$direction: $reason'),
        };
      }
      return state;
    }

    final modifiers = _modifiers;
    _started = playOut(_rules);
    _modifiers = null;
    _other = playOut(_rules);
    _modifiers = modifiers;
  }

  void whenThePlayerChecks(Direction direction) {
    _reason = _rules.rejectionOf(_game, Slide(direction));
  }

  /// The rules list every slide that changes the board.
  void whenTheValidMovesAreListed() {
    _validMoves = _rules.validMoves(_game).toList();
  }

  /// Reading the configuration failed.
  void thenTheConfigurationIsRejected() {
    expect(_configurationError, isArgumentError);
  }

  /// Leaving out the new tile of the turn, the tiles are exactly [tiles],
  /// each cell with the value of its tile; every other cell is empty.
  void thenTheTilesAre(Map<C, int> tiles) {
    final spawned = {
      for (final event in _events.whereType<TileSpawned<C>>()) event.cell,
    };
    expect({
      for (final MapEntry(:key, :value) in _after.board.contents.entries)
        if (!spawned.contains(key)) key: value.value,
    }, tiles);
  }

  /// The board holds exactly [tiles], the new ones included.
  void thenTheBoardIs(Map<C, int> tiles) {
    expect({
      for (final MapEntry(:key, :value) in _after.board.contents.entries)
        key: value.value,
    }, tiles);
  }

  /// The board has [count] tiles.
  void thenTheNumberOfTilesIs(int count) {
    expect(_after.board.contents, hasLength(count));
  }

  /// One new tile appeared on a cell that was empty after sliding, of
  /// [value] if it is given, and the turn announced it last (RN-HM-20,
  /// RN-HM §11).
  void thenOneNewTileAppeared({int? value}) {
    final spawned = _events.whereType<TileSpawned<C>>().single;
    expect(_events.last, spawned);
    expect(_after.board.cell(spawned.cell), spawned.tile);
    if (value != null) expect(spawned.tile.value, value);
  }

  /// The turn brought no new tile (RN-HM-90).
  void thenNoNewTileAppeared() {
    expect(_events.whereType<TileSpawned<C>>(), isEmpty);
  }

  /// The game used [count] powers (RN-POD-16).
  void thenThePowersUsedAre(int count) {
    expect(_after.powersUsed, count);
  }

  /// The turn of the power published exactly [events] (RN-HM-91 to 93).
  void thenThePowerEventsAre(List<MergeEvent<C>> events) {
    expect(_events, events);
  }

  /// The move built is [move].
  void thenTheMoveIs(MergeMove<C> move) {
    expect(_builtMove, move);
  }

  /// No move was built: the target is not what the power needs, or the
  /// power is not of Hexa Merge.
  void thenNoMoveIsBuilt() {
    expect(_builtMove, isNull);
  }

  /// The bar offers exactly [powers], in order (RN-HM-90, RN-POD-40).
  void thenThePowersAre(List<PowerSpec> powers) {
    expect(_powers, powers);
  }

  /// The generator is the one before the turn: a power draws nothing
  /// (RN-HM-90).
  void thenTheGeneratorIsTheGivenOne() {
    expect(_after.random, _game.random);
  }

  /// The power is not a move (RN-POD-04, 10).
  void thenThePowerIsNotAMove() {
    expect(_reason, const InvalidMove());
  }

  /// The power is a move.
  void thenThePowerIsAMove() {
    expect(_reason, isNull);
  }

  /// The powers that can rescue the game are exactly [powers], in the
  /// order of the bar (RN-POD-20, 40).
  void thenTheRescuePowersAre(List<PowerSpec> powers) {
    expect(_rescuePowers, powers);
  }

  /// The engine's game is the one given, with [count] powers used: the
  /// power was undone but not its use (RN-HM-94, RN-POD-12).
  void thenTheGameIsTheGivenOneWithPowersUsed(int count) {
    expect(_engine.state, _game.copyWith(powersUsed: count));
  }

  /// The engine waits for a rescue power or the end (RN-POD-20).
  void thenTheGameIsInRescue() {
    expect(_engine.phase, const RescuePhase());
  }

  /// The stones on the board are exactly [cells] (RN-HM-101).
  void thenTheStonesAre(Set<C> cells) {
    expect(_after.stones, cells);
  }

  /// The tiles asleep are exactly [slides], with the slides each still
  /// sleeps (RN-HM-102).
  void thenTheTilesAsleepAre(Map<C, int> slides) {
    expect(_after.asleep, slides);
  }

  /// The flower is on [cell], or there is none if [cell] is `null`
  /// (RN-HM-103).
  void thenTheFlowerIs(C? cell) {
    expect(_after.flower, cell);
  }

  /// The turn announced exactly [events] about the modifiers, in order
  /// (RN-MOD-04).
  void thenTheModifierEventsAre(List<MergeEvent<C>> events) {
    expect(
      _events.where(
        (event) =>
            event is! TilesSlid<C> &&
            event is! TilesMerged<C> &&
            event is! TileSpawned<C>,
      ),
      events,
    );
  }

  /// One stone appeared, on a cell with no tile, and the state has it
  /// (RN-HM-101).
  void thenAStoneAppearedOnAFreeCell() {
    final placed = _events.whereType<StonePlaced<C>>().single;
    expect(_after.board.cell(placed.cell), isNull);
    expect(_after.stones, contains(placed.cell));
  }

  /// The flower appeared, on a cell with no tile, and the state has it
  /// (RN-HM-103).
  void thenTheFlowerAppearedOnAFreeCell() {
    final placed = _events.whereType<FlowerPlaced<C>>().single;
    expect(_after.board.cell(placed.cell), isNull);
    expect(_after.flower, placed.cell);
  }

  /// The new tile of the turn was born asleep for [slides] slides
  /// (RN-HM-102).
  void thenTheNewTileSleeps(int slides) {
    final spawned = _events.whereType<TileSpawned<C>>().single;
    expect(_after.asleep[spawned.cell], slides);
  }

  void thenTheSlideIsAMove() {
    expect(_reason, isNull);
  }

  /// The slide is not a move (RN-HM-30, 31).
  void thenTheSlideIsNotAMove() {
    expect(_reason, const InvalidMove());
  }

  /// The rules rejected the slide.
  void thenTheSlideIsRejected() {
    expect(_turn, isA<RejectedTurn<C, MergeState<C>>>());
  }

  /// The game is exactly the one before the slide: no new tile, no points,
  /// the same generator (RN-HM-31).
  void thenNothingChanged() {
    expect(_turn?.state, same(_given));
  }

  /// The generator moved on from the one before the turn, and the seed is
  /// the same (RN-COM-42, 45).
  void thenTheGeneratorMoved() {
    expect(_after.random, isNot(_game.random));
    expect(_after.seed, _game.seed);
  }

  /// The game records [seed] as the one it started with (RN-COM-45).
  void thenTheSeedIs(int seed) {
    expect(_after.seed, seed);
  }

  /// The score is [score] (RN-HM-60, 61).
  void thenTheScoreIs(int score) {
    expect(_after.score, score);
  }

  /// Leaving out the new tile, the turn published exactly [events], in
  /// order (RN-HM §11).
  void thenTheSlideEventsAre(List<GameEvent<C>> events) {
    expect(_events.where((event) => event is! TileSpawned<C>), events);
  }

  /// The turn fused tiles into exactly [merges], each a cell and the value
  /// produced, in order.
  void thenTheMergesAre(List<(C, int)> merges) {
    expect([
      for (final TilesMerged(:cell, :tile)
          in _events.whereType<TilesMerged<C>>())
        (cell, tile.value),
    ], merges);
  }

  /// The rules list exactly the slides towards [directions], in order.
  void thenTheValidSlidesAre(List<Direction> directions) {
    expect(_validMoves, [for (final direction in directions) Slide(direction)]);
  }

  /// The engine's game is exactly the one given: board, score and
  /// generator (RN-HM-80).
  void thenTheGameIsTheGivenOne() {
    expect(_engine.state, _game);
  }

  /// The engine's game is no longer the one given: a slide played before
  /// the last one stays (RN-HM-80, limit 1).
  void thenTheGameIsNotTheGivenOne() {
    expect(_engine.state, isNot(_game));
  }

  /// Undo is available now (RN-HM-80).
  void thenUndoIsAvailable() {
    expect(_undo.canUndo, isTrue);
  }

  /// Undo is disabled now, and so is redo (RN-HM-81).
  void thenUndoIsNotAvailable() {
    expect(_undo.canUndo, isFalse);
    expect(_undo.canRedo, isFalse);
  }

  /// The game can undo but has no timer (RN-HM-80, D-33).
  void thenThereIsUndoButNoTimer() {
    expect(_session?.undo, isNotNull);
    expect(_session?.timer, isNull);
  }

  /// Both slides towards the same direction gave the same new tile on the
  /// same cell (RN-HM-82).
  void thenTheSameNewTileAppearedBothTimes() {
    TileSpawned<C> spawnedBy(MoveResult<C, MergeState<C>>? move) =>
        switch (move) {
          AcceptedMove(:final events) =>
            events.whereType<TileSpawned<C>>().single,
          _ => fail('The slide was not played: $move'),
        };
    expect(spawnedBy(_move), spawnedBy(_firstMove));
  }

  /// The player won and may keep playing (RN-HM-50, 51).
  void thenTheGameIsWonAndCanGoOn() {
    expect(_outcome, const Victory(canContinue: true));
  }

  /// The player won, but no slide is left to keep playing.
  void thenTheGameIsWonWithoutGoingOn() {
    expect(_outcome, const Victory());
  }

  /// The game is lost: no direction changes the board (RN-HM-52).
  void thenTheGameIsLost() {
    expect(_outcome, const Defeat());
  }

  /// The engine announced the victory: it waits for the player to keep
  /// playing or start anew (RN-HM-51).
  void thenTheVictoryIsAnnounced() {
    expect(_engine.phase, const VictoryPhase(canContinue: true));
  }

  /// The engine is playing again.
  void thenThePlayerIsPlaying() {
    expect(_engine.phase, const PlayingPhase());
  }

  /// The engine is in the game over phase (RN-HM-52).
  void thenTheGameIsOver() {
    expect(_engine.phase, const GameOverPhase());
  }

  /// The game goes on.
  void thenTheGameGoesOn() {
    expect(_outcome, const Ongoing());
  }

  /// The two games played or started are the same (RN-COM-41).
  void thenBothGamesAreTheSame() {
    expect(_other, isNotNull);
    expect(_other, _after);
  }

  MergeState<C> get _game =>
      _given ?? (throw StateError('Call givenTheGame first'));

  GameEngine<C, Tile, MergeMove<C>, MergeState<C>> get _engine =>
      (_session ?? (throw StateError('Call givenTheGameIsUnderway first')))
          .engine;

  IUndoable get _undo =>
      _session?.undo ?? (throw StateError('The game has no undo'));

  /// The rules as the factory wires them (RN-HM-21, 60).
  HexaMergeRules<C> get _rules => variant().createRules();

  /// The state of a new game started with [seed]; its engine is closed when
  /// the test ends.
  MergeState<C> _newGame(int seed) {
    final session = variant().createSession(NewGameOptions(seed: seed));
    addTearDown(session.engine.close);
    return session.engine.state;
  }

  /// The game after the `when…`; fails the test if the slide was rejected.
  MergeState<C> get _after {
    if (_started case final started?) return started;
    if (_move case final move?) {
      return switch (move) {
        AcceptedMove(:final state) => state,
        RejectedMove(:final reason) => fail('The slide was rejected: $reason'),
      };
    }
    return switch (_turn) {
      PlayedTurn(:final state) => state,
      RejectedTurn(:final reason) => fail('The slide was rejected: $reason'),
      null => fail('No turn was played'),
    };
  }

  /// What the turn published; nothing for a game that just started.
  List<GameEvent<C>> get _events => switch (_turn) {
    PlayedTurn(:final events) => events,
    _ when _started != null => const [],
    _ => fail('No turn was played'),
  };

  GameOutcome get _outcome => switch ((_turn, _move)) {
    (PlayedTurn(:final outcome), _) => outcome,
    (_, AcceptedMove(:final outcome)) => outcome,
    _ => fail('No turn was played'),
  };
}
