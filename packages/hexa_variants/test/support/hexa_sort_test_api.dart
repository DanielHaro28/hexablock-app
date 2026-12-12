import 'package:hexa_engine/hexa_engine.dart';
import 'package:hexa_test_support/hexa_test_support.dart';
import 'package:hexa_topologies/hexa_topologies.dart';
import 'package:hexa_variants/hexa_variants.dart';
import 'package:hexa_variants_test_support/hexa_variants_test_support.dart';
import 'package:test/test.dart';

/// Hexa Sort as a test sees it (D-176, ESTRATEGIA-PRUEBAS §5.1): its levels
/// and its games.
///
/// A test only says what happens: `given…` changes one piece of a valid
/// level or sets the catalog up and returns this API so the calls chain,
/// `when…` builds the level, opens a game or plays a move, and `then…`
/// checks what is visible afterwards. This class drives the
/// [SortLevelBuilder] and builds the factory and its sessions, so a
/// constructor that changes is fixed here and in no test (Martin, cap. 28,
/// p. 252). A session is closed when the test ends.
///
/// The level starts as the default one of [SortLevelMother]: valid, on the
/// radius-2 board of RN-HS-10, without initial stacks. The game is scored
/// with the values of D-12: 1 point per transferred tile and 100 per goal.
final class HexaSortTestApi<C extends Coord> {
  HexaSortTestApi._(this._topology, this._board);

  /// Hexa Sort on hexagons, the cell shape of every example of
  /// 02-RN-HEXA-SORT.
  static HexaSortTestApi<HexCoord> onHexagons() =>
      HexaSortTestApi._(SortLevelMother.topology, SortLevelMother.board);

  /// Hexa Sort on a 4 × 4 board with two cell types (like triangles ▲ and
  /// ▼): a level of topology `any` is played on whatever cell shape the
  /// player chose (RN-COM-75, RNF-04, D-25).
  static HexaSortTestApi<FakeCoord> onTwoCellTypes() => HexaSortTestApi._(
    SortLevelMother.twoCellTypes,
    SortLevelMother.twoCellTypesBoard,
  );

  final GridTopology<C> _topology;
  ShapeSpec _board;
  List<C>? _boardCells;
  String? _id = SortLevelMother.id;
  int? _goals = SortLevelMother.goals;
  List<TileColor>? _palette = SortLevelMother.palette;
  int? _seed = SortLevelMother.seed;
  SortGeneration? _generation = SortLevelMother.generation;
  final List<(C, ColorStack)> _stacks = [];
  SortScoringConfig _scoring = SortScoringConfig(
    pointsPerTile: 1,
    pointsPerGoal: 100,
  );

  SortLevel<C>? _level;
  InvalidSortLevel? _rejection;
  ArgumentError? _configurationError;

  Map<String, SortLevel<C>> _catalog = const {};
  GameSession<C, ColorStack, SortMove<C>, SortState<C>>? _session;
  SavedGame<SortState<C>>? _saved;
  MoveResult<C, SortState<C>>? _move;
  SortState<C>? _stateBeforeTheMove;
  Object? _startError;
  ColorStack? _tray;
  Map<C, ColorStack> _boardStacks = const {};
  int _maxPowers = 3;

  /// The family with the catalog as it is now: what a module registers
  /// (D-125).
  HexaSortFactory<C> variant() =>
      HexaSortFactory(_catalog, _scoring, maxPowers: _maxPowers);

  HexaSortTestApi<C> givenAPowerLimitOf(int limit) {
    _maxPowers = limit;
    return this;
  }

  HexaSortTestApi<C> givenTheTrayWasRerolled() {
    whenThePlayerRerolls();
    thenTheMoveIsAccepted();
    return this;
  }

  /// The configuration scores [pointsPerTile] per transferred tile and
  /// [pointsPerGoal] per goal (RNF-11, D-193).
  HexaSortTestApi<C> givenTheScoring({
    required int pointsPerTile,
    required int pointsPerGoal,
  }) {
    _scoring = SortScoringConfig(
      pointsPerTile: pointsPerTile,
      pointsPerGoal: pointsPerGoal,
    );
    return this;
  }

  /// The levels of the cell shape are [levels] (D-125).
  HexaSortTestApi<C> givenTheCatalog(Iterable<SortLevel<C>> levels) {
    _catalog = SortLevelMother.catalog(levels);
    return this;
  }

  /// The catalog files [level] under [key], which is not its id.
  HexaSortTestApi<C> givenTheCatalogFilesALevelUnder(
    String key,
    SortLevel<C> level,
  ) {
    _catalog = {key: level};
    return this;
  }

  /// The level [levelId] of the catalog was opened.
  HexaSortTestApi<C> givenTheLevelIsOpen(String levelId) {
    whenTheLevelOpens(levelId);
    return this;
  }

  /// The player already put the stack of the tray on [cell] of the open
  /// game (RN-HS-30).
  HexaSortTestApi<C> givenAStackPlacedOn(C cell) {
    whenThePlayerPlacesTheStackOn(cell);
    expect(_move, isA<AcceptedMove<C, SortState<C>>>());
    return this;
  }

  /// The game that opens offers [stack] in the tray instead of the first
  /// stack of the level's seed, RRBG; the stacks after it still come from
  /// the seed, so the next one is GGGGG (RN-HS-21). It lets a test place
  /// the stack of an example. The game is then built on the factory's
  /// rules and state but without its session: Hexa Sort has no optional
  /// capability (RN-HS-80, D-33), so nothing is lost; if it ever gets
  /// one, build it here too.
  HexaSortTestApi<C> givenTheTrayOffers(ColorStack stack) {
    _tray = stack;
    return this;
  }

  HexaSortTestApi<C> givenStacksAlreadyOnTheBoard(Map<C, ColorStack> stacks) {
    _boardStacks = stacks;
    return this;
  }

  void thenTheCellAllowsPlacement(C cell, {required bool allowed}) {
    expect(
      variant().createRules().rejectionOf(_state, PlaceStack(cell)) == null,
      allowed,
    );
  }

  void thenTheCellDoesNotExist(C cell) {
    expect(_state.board.contains(cell), isFalse);
    expect(
      _state.board.cells.expand(_state.board.neighbors),
      isNot(contains(cell)),
    );
  }

  void thenTheCountdownChangedAfterTheGoal(
    C cell,
    SortCountdownKind kind,
    int remaining,
  ) {
    final move = _move;
    expect(move, isA<AcceptedMove<C, SortState<C>>>());
    if (move is AcceptedMove<C, SortState<C>>) {
      final events = move.events.whereType<SortEvent<C>>().toList();
      final index = events.indexOf(SortCountdownChanged(cell, kind, remaining));
      expect(index, greaterThan(0));
      expect(events[index - 1], isA<GoalCompleted<C>>());
    }
  }

  /// A game of the level [levelId] of the current catalog was saved
  /// (RN-COM-33).
  HexaSortTestApi<C> givenASavedGameOfTheLevel(String levelId) {
    final session = _track(
      variant().createSession(NewGameOptions(seed: 0, levelId: levelId)),
    );
    _saved = session.snapshot();
    return this;
  }

  /// The level is won with [goals] goals.
  HexaSortTestApi<C> givenTheGoals(int goals) {
    _goals = goals;
    return this;
  }

  /// The level uses the colors of [palette].
  HexaSortTestApi<C> givenThePalette(List<TileColor> palette) {
    _palette = palette;
    return this;
  }

  /// The level's generator starts from [seed].
  HexaSortTestApi<C> givenTheSeed(int seed) {
    _seed = seed;
    return this;
  }

  /// The random stacks have [minHeight] to [maxHeight] tiles in up to
  /// [maxBlocks] blocks.
  /// The ones not given are those of [SortLevelMother.generation].
  HexaSortTestApi<C> givenTheGeneration({
    int? minHeight,
    int? maxHeight,
    int? maxBlocks,
  }) {
    const defaults = SortLevelMother.generation;
    _generation = SortGeneration(
      minHeight: minHeight ?? defaults.minHeight,
      maxHeight: maxHeight ?? defaults.maxHeight,
      maxBlocks: maxBlocks ?? defaults.maxBlocks,
    );
    return this;
  }

  /// The board has the shape [spec] instead of the default one.
  HexaSortTestApi<C> givenTheBoardShape(ShapeSpec spec) {
    _board = spec;
    return this;
  }

  /// The board has exactly [cells]: the `board` of a level.
  HexaSortTestApi<C> givenTheBoardCells(Iterable<C> cells) {
    _boardCells = List.of(cells);
    return this;
  }

  /// The level starts with [stack] on [cell].
  HexaSortTestApi<C> givenAnInitialStack(C cell, ColorStack stack) {
    _stacks.add((cell, stack));
    return this;
  }

  /// The level starts with a stack of [stack] on every cell of the board
  /// but [empty].
  HexaSortTestApi<C> givenInitialStacksEverywhereBut(
    Set<C> empty,
    ColorStack stack,
  ) {
    for (final cell in _boardCells ?? _topology.cellsOf(_board)) {
      if (!empty.contains(cell)) _stacks.add((cell, stack));
    }
    return this;
  }

  /// The level never says how many goals it has.
  HexaSortTestApi<C> givenNoGoals() {
    _goals = null;
    return this;
  }

  /// The level has no id.
  HexaSortTestApi<C> givenNoId() {
    _id = null;
    return this;
  }

  /// The level is built from what was given (RN-HS-11, 12).
  void whenTheLevelIsBuilt() {
    try {
      _level = _build();
    } on InvalidSortLevel catch (rejection) {
      _rejection = rejection;
    } on ArgumentError catch (error) {
      _configurationError = error;
    }
  }

  SortLevel<C> _build() {
    final builder = SortLevelBuilder(_topology);
    if (_id case final id?) builder.withId(id);
    if (_goals case final goals?) builder.withGoals(goals);
    if (_palette case final palette?) builder.withPalette(palette);
    if (_seed case final seed?) builder.withSeed(seed);
    if (_generation case final generation?) builder.withGeneration(generation);
    if (_boardCells case final cells?) {
      builder.withBoardCells(cells);
    } else {
      builder.withBoardShape(_board);
    }
    for (final (cell, stack) in _stacks) {
      builder.withInitialStack(cell, stack);
    }
    return builder.build();
  }

  /// The level [levelId] opens in a new game started with [seed]
  /// (RN-HS-72, D-125).
  void whenTheLevelOpens(String levelId, {int seed = 0}) =>
      _start(NewGameOptions(seed: seed, levelId: levelId));

  /// A new game starts without naming a level.
  void whenAGameStartsWithoutALevel() => _start(NewGameOptions(seed: 0));

  /// The saved game continues (RN-COM-34, D-165).
  void whenTheSavedGameContinues() {
    final saved = _saved ?? (throw StateError('no saved game was given'));
    _session = _track(variant().continueSession(saved));
  }

  /// The player puts the stack of the tray on [cell] (RN-HS-30).
  void whenThePlayerPlacesTheStackOn(C cell) => _submit(PlaceStack(cell));

  void whenThePlayerHammers(C cell) => _submitPower(SortHammer.id, cell);

  void whenThePlayerSwaps(C first, C second) =>
      _submitPower(SortSwap.id, (first, second));

  void whenThePlayerRerolls() => _submitPower(SortReroll.id, null);

  void _submitPower(String id, Object? target) =>
      _submit(sortPowerMoveOf<C>(id, target) ?? fail('no move for $id'));

  void _submit(SortMove<C> move) {
    _stateBeforeTheMove = _state;
    _move = _game.engine.submit(move);
  }

  /// The factory is registered with the catalog as it is now (D-125).
  void whenTheVariantIsConfigured() {
    try {
      variant();
    } on ArgumentError catch (error) {
      _configurationError = error;
    }
  }

  void _start(NewGameOptions options) {
    try {
      final session = variant().createSession(options);
      final tray = _tray;
      final rules = variant().createRules();
      _session = _track(
        tray == null && _boardStacks.isEmpty
            ? session
            : GameSession(
                GameEngine(
                  rules,
                  session.engine.state.copyWith(
                    tray: tray,
                    board: session.engine.state.board.withCells(_boardStacks),
                  ),
                  powers: rules,
                ),
              ),
      );
      if (tray != null || _boardStacks.isNotEmpty) session.engine.close();
    } on ArgumentError catch (error) {
      _startError = error;
    }
  }

  GameSession<C, ColorStack, SortMove<C>, SortState<C>> _track(
    GameSession<C, ColorStack, SortMove<C>, SortState<C>> session,
  ) {
    addTearDown(session.engine.close);
    return session;
  }

  /// The level was accepted.
  void thenTheLevelIsAccepted() {
    expect(_rejection, isNull, reason: 'the level was rejected');
    expect(_level, isNotNull);
  }

  /// The configuration was rejected: the topology does not know the board
  /// shape, a programming error and not an invalid level.
  void thenTheConfigurationIsRejected() {
    expect(_level, isNull, reason: 'the level was accepted');
    expect(_configurationError, isArgumentError);
  }

  /// The level was rejected because of [problem] (RN-HS-12).
  void thenTheLevelIsRejectedBecause(SortLevelProblem problem) {
    expect(_level, isNull, reason: 'the level was accepted');
    expect(_rejection?.problem, problem);
  }

  /// The board has [count] cells: the one of the open game or, before a
  /// game opens, the one of the built level.
  void thenTheBoardHasCells(int count) {
    expect(_shownBoard.cells, hasLength(count));
  }

  /// The level starts with [stack] on [cell].
  void thenTheLevelHasTheStack(C cell, ColorStack stack) {
    expect(_acceptedLevel.board.cell(cell), stack);
  }

  /// The board has [count] empty cells: the one of the open game or, before
  /// a game opens, the one of the built level.
  void thenTheNumberOfEmptyCellsIs(int count) {
    expect(_shownBoard.emptyCells, hasLength(count));
  }

  /// The game shows [stack] on [cell].
  void thenTheBoardHasTheStack(C cell, ColorStack stack) {
    expect(_state.board.cell(cell), stack);
  }

  /// The game shows [cell] empty: no stack stands on it.
  void thenTheCellIsEmpty(C cell) {
    expect(_state.board.cell(cell), isNull);
  }

  /// The game shows [met] goals met out of the [of] of the level
  /// (RN-HS-52, 72).
  void thenTheGoalsAre({required int met, required int of}) {
    expect((_state.goalsMet, _state.goals), (met, of));
  }

  /// The tray offers [stack] (RN-HS-20).
  void thenTheTrayOffers(ColorStack stack) {
    expect(_state.tray, stack);
  }

  /// The score is [score].
  void thenTheScoreIs(int score) {
    expect(_state.score, score);
  }

  /// The player placed [moves] stacks (RN-HS-61, 71).
  void thenTheMovesAre(int moves) {
    expect(_state.moves, moves);
  }

  /// The move won the level: the game is over and cannot go on (RN-HS-52,
  /// RN-COM-31).
  void thenTheLevelIsWon() {
    expect(
      _move,
      isA<AcceptedMove<C, SortState<C>>>().having(
        (move) => move.outcome,
        'outcome',
        const Victory(),
      ),
    );
    expect(_game.engine.phase, const VictoryPhase(canContinue: false));
  }

  /// The move lost the level: the game is over (RN-HS-53, RN-COM-31).
  void thenTheLevelIsLost() {
    expect(
      _move,
      isA<AcceptedMove<C, SortState<C>>>().having(
        (move) => move.outcome,
        'outcome',
        const Defeat(),
      ),
    );
    expect(_game.engine.phase, const GameOverPhase());
  }

  /// The state records [seed] as the seed of the game (RN-COM-45).
  void thenTheRecordedSeedIs(int seed) {
    expect(_state.seed, seed);
  }

  /// The game is the one of the level [levelId] (D-104).
  void thenThePlayedLevelIs(String levelId) {
    expect(_state.levelId, levelId);
  }

  /// The game did not start: the factory threw an [ArgumentError] (D-125).
  void thenTheGameIsRefused() {
    expect(_session, isNull, reason: 'a game started');
    expect(_startError, isArgumentError);
  }

  /// The game is paused (RN-COM-34, D-111).
  void thenTheGameIsPaused() {
    expect(_game.engine.phase, isA<PausedPhase>());
  }

  void thenTheGameIsInRescue() =>
      expect(_game.engine.phase, isA<RescuePhase>());

  void thenTheGameIsPlaying() =>
      expect(_game.engine.phase, isA<PlayingPhase>());

  void thenThePowerUsesAre(int count) => expect(_state.powersUsed, count);

  void thenTheTrayAndGeneratorAreUnchanged() {
    expect(_state.tray, _stateBeforeTheMove?.tray);
    expect(_state.random, _stateBeforeTheMove?.random);
  }

  void thenTheTrayWasDrawnFromTheGenerator() {
    final before = _stateBeforeTheMove ?? fail('no turn played');
    final level = before.level;
    final (stack, random) = RandomStackSource(
      level.palette,
      level.generation,
    ).next(before.random);
    expect(_state.tray, stack);
    expect(_state.random, random);
    expect(_state.board, before.board);
  }

  /// The game has no undo (RN-HS-80, D-33).
  void thenTheGameCannotBeUndone() {
    expect(_game.undo, isNull);
  }

  /// The move was rejected and nothing changed (RN-COM-21).
  void thenTheMoveIsRejected() {
    expect(_move, isA<RejectedMove<C, SortState<C>>>());
    expect(_state, _stateBeforeTheMove);
  }

  /// The move was rejected because the game is over, not because of the
  /// cell, and nothing changed (RN-COM-31).
  void thenTheMoveIsRejectedBecauseTheGameIsOver() {
    expect(
      _move,
      isA<RejectedMove<C, SortState<C>>>().having(
        (move) => move.reason,
        'reason',
        isA<NotAcceptingMoves>(),
      ),
    );
    expect(_state, _stateBeforeTheMove);
  }

  /// The move was played and the game goes on.
  void thenTheMoveIsAccepted() {
    expect(
      _move,
      isA<AcceptedMove<C, SortState<C>>>().having(
        (move) => move.outcome,
        'outcome',
        isA<Ongoing>(),
      ),
    );
  }

  /// The turn told, in this order, exactly [events] of the game's own
  /// (RN-HS §11, RN-COM-25); those of the engine are left out.
  void thenTheTurnTold(List<SortEvent<C>> events) {
    expect(_move?.events.whereType<SortEvent<C>>(), events);
  }

  /// The stack of the tray may go on [count] cells, none of them in
  /// [occupied] (RN-HS-30, 31).
  void thenTheStackCanGoOnCells(int count, {Set<C> occupied = const {}}) {
    final cells = [
      for (final move in variant().createRules().validMoves(_state)) move.cell,
    ];
    expect(cells, hasLength(count));
    expect(cells.toSet().intersection(occupied), isEmpty);
  }

  /// The game measures no time (D-33).
  void thenTheGameIsNotTimed() {
    expect(_game.timer, isNull);
  }

  SortLevel<C> get _acceptedLevel {
    thenTheLevelIsAccepted();
    return _level!;
  }

  GameSession<C, ColorStack, SortMove<C>, SortState<C>> get _game =>
      _session ?? (throw StateError('no game was opened'));

  SortState<C> get _state => _game.engine.state;

  Board<C, ColorStack> get _shownBoard =>
      _session?.engine.state.board ?? _acceptedLevel.board;
}
