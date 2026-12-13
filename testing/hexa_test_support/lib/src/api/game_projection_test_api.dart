import 'package:hexa_application/hexa_application.dart';
import 'package:hexa_engine/hexa_engine.dart';
import 'package:test/test.dart';

import '../application/either_values.dart';
import '../application/fake_economy_files.dart';
import '../application/fake_level_repository.dart';
import '../application/fake_profile_repository.dart';
import '../application/fake_progress_repository.dart';
import '../application/fake_saved_game_repository.dart';
import '../application/fake_spend_ledger_repository.dart';
import '../application/fake_wallet_snapshot_repository.dart';
import '../engine/fake_cell.dart';
import '../engine/fake_clock.dart';
import '../engine/fake_coord.dart';
import '../engine/fake_rules.dart';
import '../engine/fake_variant_family.dart';
import '../mothers/economy_mother.dart';

/// Typed extra data projected for the fake variant in tests.
final class FakeVariantExtra {
  const FakeVariantExtra({required this.steps, required this.isLevelBased});

  final List<String> steps;
  final bool isLevelBased;

  @override
  bool operator ==(Object other) =>
      other is FakeVariantExtra &&
      other.isLevelBased == isLevelBased &&
      _sameSteps(other.steps);

  bool _sameSteps(List<String> others) {
    if (others.length != steps.length) return false;
    for (var i = 0; i < steps.length; i++) {
      if (others[i] != steps[i]) return false;
    }
    return true;
  }

  @override
  int get hashCode => Object.hash(isLevelBased, Object.hashAll(steps));
}

/// Typed preview data projected for [FakeMove] in tests.
final class FakeMovePreviewData {
  const FakeMovePreviewData(this.coordKey, this.label);

  final String coordKey;
  final String label;

  @override
  bool operator ==(Object other) =>
      other is FakeMovePreviewData &&
      other.coordKey == coordKey &&
      other.label == label;

  @override
  int get hashCode => Object.hash(coordKey, label);
}

/// Test implementation of [IVariantProjectionMapper] for [FakeState] and
/// [FakeMove] without referencing any real variant or topology.
final class FakeVariantProjectionMapper
    implements
        IVariantProjectionMapper<
          FakeCoord,
          FakeCell,
          FakeMove,
          FakeState,
          String,
          String,
          FakeMovePreviewData,
          FakeVariantExtra
        > {
  const FakeVariantProjectionMapper();

  @override
  String coordKey(FakeCoord coord) => '${coord.x},${coord.y}';

  @override
  String cellData(FakeCell cell) => cell.label;

  @override
  FakeVariantExtra extraOf(FakeState state) => FakeVariantExtra(
    steps: List.unmodifiable(state.steps),
    isLevelBased: state is ILevelBased,
  );

  @override
  String? variantEventOf(GameEvent<FakeCoord> event) => switch (event) {
    FakeEvent(:final label) => 'fake:$label',
    _ => null,
  };

  @override
  RejectionProjection rejectionOf(RejectionReason reason) => switch (reason) {
    CellOccupied(:final cell) => RejectionProjection(
      'cell-occupied',
      details: {'coord': coordKey(cell)},
    ),
    InvalidMove() => RejectionProjection('invalid-move'),
    _ => RejectionProjection('unknown-rejection'),
  };

  @override
  FakeMovePreviewData previewOf(FakeMove move) =>
      FakeMovePreviewData(coordKey(move.cell), move.label);
}

/// Testing API for [GameProjector] and Layer 2 game projections (T-33, D-176).
final class GameProjectionTestApi {
  GameProjectionTestApi()
    : _projector =
          const GameProjector<
            FakeCoord,
            FakeCell,
            FakeMove,
            FakeState,
            String,
            String,
            FakeMovePreviewData,
            FakeVariantExtra
          >(FakeVariantProjectionMapper());

  final GameProjector<
    FakeCoord,
    FakeCell,
    FakeMove,
    FakeState,
    String,
    String,
    FakeMovePreviewData,
    FakeVariantExtra
  >
  _projector;

  late ActiveGameSession<FakeCoord, FakeCell, FakeMove, FakeState> _session;
  late FakeSavedGameRepository<FakeState> _savedGames;
  late GameOwner _owner;
  late StartGameUseCase<FakeCoord, FakeCell, FakeMove, FakeState> _startGame;
  late ApplyMoveUseCase<FakeCoord, FakeCell, FakeMove, FakeState> _applyMove;
  late CheckMoveUseCase<FakeCoord, FakeCell, FakeMove, FakeState> _checkMove;
  late PauseGameUseCase<FakeCoord, FakeCell, FakeMove, FakeState> _pauseGame;
  late ResumeGameUseCase<FakeCoord, FakeCell, FakeMove, FakeState> _resumeGame;
  late UndoMoveUseCase<FakeCoord, FakeCell, FakeMove, FakeState> _undoMove;
  late RedoMoveUseCase<FakeCoord, FakeCell, FakeMove, FakeState> _redoMove;
  late EndRescueUseCase<FakeCoord, FakeCell, FakeMove, FakeState> _endRescue;

  int _applyCalls = 0;
  int _applyCallsBeforeLastProjection = 0;
  FakeClock _clock = FakeClock();

  GameSnapshot<FakeCoord, FakeState>? _lastSnapshot;
  GameTurnOutcome<FakeCoord, FakeState>? _lastOutcome;
  EndRescueOutcome<FakeCoord, FakeState>? _lastEndRescue;

  GameStateProjection<String, FakeVariantExtra>? _projectedState;
  TurnOutcomeProjection<String, String, FakeVariantExtra>? _projectedTurn;
  EndRescueOutcomeProjection<String, FakeVariantExtra>? _projectedEndRescue;
  MovePreviewProjection<FakeMovePreviewData>? _projectedPreview;
  GamePhaseProjection? _projectedPhase;

  /// Configures an infinite high-score game without starting it.
  GameProjectionTestApi givenAnInfiniteGame({
    int width = 3,
    int pointsPerTurn = 10,
    int? undoLimit,
    bool allowsRedo = true,
    bool canContinueOnVictory = false,
    bool Function(FakeState)? victoryWhen,
  }) {
    _clock = FakeClock();
    _setup(
      FakeVariantFamily(
        width: width,
        undoLimit: undoLimit,
        allowsRedo: allowsRedo,
        clock: _clock,
        rules: () => FakeRules(
          pointsPerTurn: pointsPerTurn,
          canContinue: canContinueOnVictory,
          victoryWhen: victoryWhen,
          powers: const FakePowers(),
          onApply: () => _applyCalls++,
        ),
      ),
    );
    return this;
  }

  /// Configures and starts an infinite high-score game.
  Future<GameProjectionTestApi> givenAStartedInfiniteGame({
    int width = 3,
    int pointsPerTurn = 10,
    int? undoLimit,
    bool allowsRedo = true,
    bool canContinueOnVictory = false,
    bool Function(FakeState)? victoryWhen,
    int seed = 1,
  }) async {
    givenAnInfiniteGame(
      width: width,
      pointsPerTurn: pointsPerTurn,
      undoLimit: undoLimit,
      allowsRedo: allowsRedo,
      canContinueOnVictory: canContinueOnVictory,
      victoryWhen: victoryWhen,
    );
    _lastSnapshot = await _startGame
        .execute(StartNew(NewGameOptions(seed: seed)))
        .right;
    return this;
  }

  /// Configures and starts a level-based game with [levelId].
  Future<GameProjectionTestApi> givenAStartedLevelGame({
    String levelId = 'level-01',
    int width = 3,
    int pointsPerTurn = 15,
    bool Function(FakeState)? victoryWhen,
    bool withRescuePowers = false,
    int seed = 1,
  }) async {
    _clock = FakeClock();
    _setup(
      FakeVariantFamily(
        levels: {levelId: width},
        clock: _clock,
        rules: () => FakeRules(
          pointsPerTurn: pointsPerTurn,
          victoryWhen: victoryWhen,
          powers: withRescuePowers ? const FakePowers() : null,
          onApply: () => _applyCalls++,
        ),
      ),
      withWallet: withRescuePowers,
    );
    _lastSnapshot = await _startGame
        .execute(StartNew(NewGameOptions(seed: seed, levelId: levelId)))
        .right;
    return this;
  }

  /// Plays a move at column [x] (row 0) during test arrangement.
  Future<GameProjectionTestApi> givenAMoveWasPlayed(
    int x, {
    String label = 'x',
  }) async {
    _lastOutcome = await _applyMove
        .execute(FakeMove(FakeCoord(x, 0), label))
        .right;
    _lastSnapshot = _lastOutcome?.snapshot;
    return this;
  }

  /// Advances the fake clock by [duration] during test arrangement.
  GameProjectionTestApi givenTimePassed(Duration duration) {
    _clock.advance(duration);
    return this;
  }

  /// Pauses the active game during test arrangement.
  Future<GameProjectionTestApi> givenTheGameWasPaused() async {
    _lastSnapshot = await _pauseGame.execute(()).right;
    return this;
  }

  /// Resumes the paused game during test arrangement.
  Future<GameProjectionTestApi> givenTheGameWasResumed() async {
    _lastSnapshot = await _resumeGame.execute(()).right;
    return this;
  }

  /// Undoes the last turn during test arrangement.
  Future<GameProjectionTestApi> givenTheLastMoveWasUndone() async {
    _lastSnapshot = await _undoMove.execute(()).right;
    return this;
  }

  /// Redoes the last undone turn during test arrangement.
  Future<GameProjectionTestApi> givenTheLastMoveWasRedone() async {
    _lastSnapshot = await _redoMove.execute(()).right;
    return this;
  }

  /// Ends a rescue offer during test arrangement.
  Future<GameProjectionTestApi> givenRescueWasEnded() async {
    _lastEndRescue = await _endRescue.execute(()).right;
    _lastSnapshot = _lastEndRescue?.snapshot;
    return this;
  }

  void _setup(FakeVariantFamily family, {bool withWallet = false}) {
    _applyCalls = 0;
    final profiles = FakeProfileRepository();
    const game = GameKey('fake-game', 'fake-shape');
    _owner = GameOwner(profiles, game);
    _savedGames = FakeSavedGameRepository<FakeState>();
    _session = ActiveGameSession<FakeCoord, FakeCell, FakeMove, FakeState>();
    final progress = FakeProgressRepository();
    final wallet = withWallet
        ? GetWalletUseCase(
            profiles,
            progress,
            FakeLevelRepository(),
            FakeSpendLedgerRepository(),
            FakeWalletSnapshotRepository(),
            FakeEconomyConfig(EconomyMother.config(startingGift: 500)),
            FakeShopCatalog(
              ShopCatalog([
                for (final power in [FakePower.clear, FakePower.wait])
                  ShopItem(
                    id: power.spec.id,
                    power: power.spec.id,
                    kind: ShopItemKind.power,
                    price: 35,
                    order: 1,
                    name: const {'en': 'Power', 'es': 'Poder'},
                  ),
              ]),
            ),
          )
        : null;

    _startGame = StartGameUseCase(family, _savedGames, _owner, _session);
    _applyMove = ApplyMoveUseCase(
      _session,
      _savedGames,
      _owner,
      wallet: wallet,
    );
    _checkMove = CheckMoveUseCase(_session);
    _pauseGame = PauseGameUseCase(_session, _savedGames, _owner);
    _resumeGame = ResumeGameUseCase(_session);
    _undoMove = UndoMoveUseCase(_session, _savedGames, _owner);
    _redoMove = RedoMoveUseCase(_session, _savedGames, _owner);
    _endRescue = EndRescueUseCase(_session, _savedGames, _owner);
  }

  /// Projects the latest snapshot without running any turn.
  void whenTheSnapshotIsProjected() {
    _applyCallsBeforeLastProjection = _applyCalls;
    _projectedState = _projector.projectSnapshot(_lastSnapshot!);
  }

  /// Projects the latest snapshot after reading a fresh snapshot from the
  /// active session (so elapsed timer time is captured).
  void whenTheCurrentSessionSnapshotIsProjected() {
    _applyCallsBeforeLastProjection = _applyCalls;
    _projectedState = _projector.projectSnapshot(_session.snapshot!);
  }

  /// Projects the latest turn outcome without running any turn.
  void whenTheTurnOutcomeIsProjected() {
    _applyCallsBeforeLastProjection = _applyCalls;
    _projectedTurn = _projector.projectTurnOutcome(_lastOutcome!);
    _projectedState = _projectedTurn?.state;
  }

  /// Projects the latest end-rescue outcome without running any turn.
  void whenTheEndRescueOutcomeIsProjected() {
    _applyCallsBeforeLastProjection = _applyCalls;
    _projectedEndRescue = _projector.projectEndRescueOutcome(_lastEndRescue!);
    _projectedState = _projectedEndRescue?.state;
  }

  /// Checks a move at [x] and projects its preview.
  Future<void> whenAMovePreviewIsProjected(int x, {String label = 'p'}) async {
    final move = FakeMove(FakeCoord(x, 0), label);
    final reason = await _checkMove.execute(move).right;
    _applyCallsBeforeLastProjection = _applyCalls;
    _projectedPreview = _projector.projectPreview(move, reason);
  }

  /// Projects any [GamePhase] directly.
  void whenAPhaseIsProjected(GamePhase phase) {
    _applyCallsBeforeLastProjection = _applyCalls;
    _projectedPhase = _projector.projectPhase(phase);
  }

  /// Asserts that projecting did not execute [FakeRules.apply] again.
  void thenNoTurnWasReplayed() {
    expect(_applyCalls, _applyCallsBeforeLastProjection);
  }

  /// Asserts the projected board has [cellCount] cells in reading order
  /// and cell [coordKey] equals [content].
  void thenTheBoardHas({
    required int cellCount,
    required int occupiedCount,
    String? coordKey,
    String? content,
  }) {
    final board = _projectedState!.board;
    expect(board.cellCount, cellCount);
    expect(board.occupiedCount, occupiedCount);
    if (coordKey != null) {
      expect(board.cellByKey(coordKey)?.content, content);
    }
  }

  /// Asserts that mutating projected collections throws [UnsupportedError].
  void thenTheProjectionsAreImmutable() {
    final state = _projectedState!;
    expect(
      () => state.board.cells.add(
        const BoardCellProjection(coordKey: '9,9', content: null),
      ),
      throwsUnsupportedError,
    );
    expect(() => state.extra.steps.add('hack'), throwsUnsupportedError);
    if (_projectedTurn case final turn?) {
      expect(
        () => turn.events.add(const StateRestoredEventProjection()),
        throwsUnsupportedError,
      );
      if (turn.rejection case final rejection?) {
        expect(() => rejection.details['x'] = 'y', throwsUnsupportedError);
      }
    }
  }

  /// Asserts the projected phase equals [expected].
  void thenThePhaseIs(GamePhaseProjection expected) {
    expect(_projectedPhase ?? _projectedState?.phase, expected);
  }

  /// Asserts the projected level id equals [expected].
  void thenTheLevelIdIs(String? expected) {
    expect(_projectedState!.levelId, expected);
  }

  /// Asserts the projected score equals [expected].
  void thenTheScoreIs(int expected) {
    expect(_projectedState!.score, expected);
  }

  /// Asserts the projected active time equals [expected].
  void thenTheActiveTimeIs(Duration? expected) {
    expect(_projectedState!.activeTime, expected);
  }

  /// Asserts undo/redo flags and step count on [GameActionsProjection].
  void thenUndoActionsAre({
    required bool? canUndo,
    required bool? canRedo,
    required int undoSteps,
  }) {
    final actions = _projectedState!.actions;
    expect(actions.canUndo, canUndo);
    expect(actions.canRedo, canRedo);
    expect(actions.undoSteps, undoSteps);
  }

  /// Asserts that the projected turn outcome was accepted and produced [events]
  /// in exact order.
  void thenTheTurnWasAcceptedWithEvents(
    List<GameEventProjection<String>> expectedEvents,
  ) {
    final turn = _projectedTurn!;
    expect(turn.accepted, isTrue);
    expect(turn.rejection, isNull);
    expect(turn.events, expectedEvents);
  }

  /// Asserts that the projected turn outcome was rejected with [code] and
  /// [details].
  void thenTheTurnWasRejectedWith(
    String code, {
    Map<String, String> details = const {},
  }) {
    final turn = _projectedTurn!;
    expect(turn.accepted, isFalse);
    expect(turn.rejection, RejectionProjection(code, details: details));
    expect(turn.events, [
      MoveRejectedEventProjection<String>(
        RejectionProjection(code, details: details),
      ),
    ]);
  }

  /// Asserts the projected preview validity and optional rejection code.
  void thenThePreviewIs({required bool isValid, String? rejectionCode}) {
    final preview = _projectedPreview!;
    expect(preview.isValid, isValid);
    expect(preview.rejection?.code, rejectionCode);
  }

  /// Asserts that powers metadata was projected on the current state.
  void thenThePowersAreProjected() {
    final powers = _projectedState!.powers;
    expect(powers, isNotNull);
    expect(powers!.max, greaterThan(0));
  }
}
