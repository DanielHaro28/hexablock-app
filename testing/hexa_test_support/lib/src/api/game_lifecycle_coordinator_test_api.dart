import 'package:hexa_application/hexa_application.dart';
import 'package:hexa_engine/hexa_engine.dart';
import 'package:test/test.dart';

import '../application/fake_logger.dart';
import '../application/fake_profile_repository.dart';
import '../application/fake_progress_repository.dart';
import '../application/fake_saved_game_repository.dart';
import '../application/fake_unit_of_work.dart';
import '../engine/fake_cell.dart';
import '../engine/fake_clock.dart';
import '../engine/fake_coord.dart';
import '../engine/fake_rules.dart';
import '../engine/fake_variant_family.dart';
import '../mothers/board_mother.dart';
import '../mothers/profile_mother.dart';
import '../mothers/progress_mother.dart';
import '../mothers/snapshot_mother.dart';

/// Testing API for [GameLifecycleCoordinator] (D-176, T-38).
final class GameLifecycleCoordinatorTestApi {
  static const _game = GameKey('fake-game', 'fake-shape');

  final FakeProgressRepository _progress = FakeProgressRepository();
  final FakeProfileRepository _profiles = FakeProfileRepository(
    guestCreatedAt: ProfileMother.createdAt,
  );
  final FakeSavedGameRepository<FakeState> _savedGames =
      FakeSavedGameRepository<FakeState>();
  final FakeClock _clock = FakeClock(startDate: ProgressMother.now);
  final FakeUnitOfWork _unit = FakeUnitOfWork();

  bool _handlesCompletion = false;
  bool _startFails = false;
  bool _saveRecordFails = false;
  bool _leaveFails = false;
  bool _discardFails = false;
  bool _hasDiscardCommand = true;
  int _seed = 1;
  int _leaveCalls = 0;
  int _discardCalls = 0;
  bool _hasActiveGame = false;
  bool _sessionActive = true;
  int? _leaveWarnedScore;

  late final ActiveGameSession<FakeCoord, FakeCell, FakeMove, FakeState>
  _activeSession =
      ActiveGameSession<FakeCoord, FakeCell, FakeMove, FakeState>();
  late final GameOwner _owner = GameOwner(_profiles, _game);
  GameProgressConsolidator<FakeCoord, FakeState>? _consolidator;
  GameLifecycleCoordinator<FakeCoord, FakeState>? _coordinator;

  GameStartOutcome<FakeCoord, FakeState>? _startOutcome;
  GameReplaceOutcome<FakeCoord, FakeState>? _replaceOutcome;
  GameLeaveOutcome? _leaveOutcome;
  Either<AppFailure, GameTurnOutcome<FakeCoord, FakeState>>? _followUpMove;

  /// Configures a saved game in storage with [score].
  GameLifecycleCoordinatorTestApi givenASavedGameWith({required int score}) {
    const key = SavedGameKey(ProfileId.guest, _game);
    final base = SnapshotMother.savedGame(played: 1, cells: 3);
    _savedGames.writeImmediately(
      key,
      SavedGame(
        FakeState(base.state.board, score: score),
        undo: base.undo,
        activeTime: base.activeTime,
      ),
    );
    return this;
  }

  /// Configures an existing high-score [record].
  GameLifecycleCoordinatorTestApi givenTheRecord(int record) {
    _progress.save(
      ProfileId.guest,
      _game,
      ProgressMother.record(score: record, at: _clock.now()),
    );
    return this;
  }

  /// Configures whether the session handles completion itself.
  GameLifecycleCoordinatorTestApi givenHandlesCompletion(bool value) {
    _handlesCompletion = value;
    return this;
  }

  /// Marks the active session as closed before leaving starts.
  GameLifecycleCoordinatorTestApi givenSessionIsInactive() {
    _sessionActive = false;
    return this;
  }

  /// Makes starting a new game fail with [PersistenceException].
  GameLifecycleCoordinatorTestApi givenStartFails() {
    _startFails = true;
    return this;
  }

  /// Makes saving progress fail with [PersistenceException].
  GameLifecycleCoordinatorTestApi givenSavingRecordFails() {
    _saveRecordFails = true;
    _progress.failSaves();
    return this;
  }

  /// Makes the first leave removal fail with [PersistenceException].
  GameLifecycleCoordinatorTestApi givenLeaveFails() {
    _leaveFails = true;
    return this;
  }

  /// Makes discard removal fail as well.
  GameLifecycleCoordinatorTestApi givenDiscardFails() {
    _discardFails = true;
    return this;
  }

  /// Omits the optional discard command when calling `leave`.
  GameLifecycleCoordinatorTestApi givenNoDiscardCommand() {
    _hasDiscardCommand = false;
    return this;
  }

  /// Prepares an active game session before `whenReplacingWithANewGame`.
  GameLifecycleCoordinatorTestApi givenAnActiveGame() {
    _hasActiveGame = true;
    return this;
  }

  /// Records a prior failed leave attempt so the next `whenLeaving` is a retry.
  GameLifecycleCoordinatorTestApi givenLeaveWarnedOnce({int activeScore = 0}) {
    _leaveWarnedScore = activeScore;
    return this;
  }

  GameProgressConsolidator<FakeCoord, FakeState> get _progressConsolidator {
    if (_consolidator != null) return _consolidator!;
    return _consolidator = GameProgressConsolidator<FakeCoord, FakeState>(
      record: RecordUseCases(
        game: _game,
        getProgress: ExceptionAspect(
          GetProgressUseCase(_progress, _profiles, owner: _owner),
          FakeLogger(),
          name: 'lifecycle-get-progress',
        ),
        saveProgress: ExceptionAspect(
          _saveRecordFails
              ? const _FailingService<GameResult, VariantProgress>(
                  PersistenceException(),
                )
              : SaveProgressUseCase(_progress, _owner, _clock, _unit),
          FakeLogger(),
          name: 'lifecycle-save-progress',
        ),
      ),
    );
  }

  GameLifecycleCoordinator<FakeCoord, FakeState> _build() {
    if (_coordinator != null) return _coordinator!;
    final family = FakeVariantFamily(width: 4);
    final startUseCase = StartGameUseCase(
      family,
      _savedGames,
      _owner,
      _activeSession,
    );
    return _coordinator = GameLifecycleCoordinator<FakeCoord, FakeState>(
      startGame: ExceptionAspect(
        _startFails ? _FailingStartOnNew(startUseCase) : startUseCase,
        FakeLogger(),
        name: 'lifecycle-start',
      ),
      progress: _progressConsolidator,
      handlesCompletion: _handlesCompletion,
    );
  }

  /// Starts a new game through the coordinator.
  Future<void> whenStartingANewGame() async {
    _startOutcome = await _build().start(
      StartNew(NewGameOptions(seed: _seed++)),
    );
  }

  Future<void> _ensureActiveGame() async {
    if (!_hasActiveGame || _activeSession.snapshot != null) return;
    await _owner.resolve();
    final family = FakeVariantFamily(width: 4);
    final start = StartGameUseCase(family, _savedGames, _owner, _activeSession);
    await start.execute(StartNew(NewGameOptions(seed: _seed++)));
  }

  /// Replaces the active game with a new one.
  Future<void> whenReplacingWithANewGame({required int currentScore}) async {
    await _ensureActiveGame();
    final current = _activeSession.snapshot;
    final active = current == null
        ? null
        : GameSnapshot<FakeCoord, FakeState>(
            state: FakeState(current.state.board, score: currentScore),
            phase: current.phase,
            canPause: current.canPause,
            canResume: current.canResume,
            canContinue: current.canContinue,
            canEndRescue: current.canEndRescue,
            isEnded: current.isEnded,
            canUndo: current.canUndo,
            canRedo: current.canRedo,
            undoSteps: current.undoSteps,
            powersUsed: current.powersUsed,
            supportsPowers: current.supportsPowers,
            levelId: current.levelId,
            awaitingPayment: current.awaitingPayment,
            activeTime: current.activeTime,
            token: current.token,
          );
    _replaceOutcome = await _build().replace(
      nextOptions: StartNew(NewGameOptions(seed: _seed++)),
      current: active,
      onAccepted: () {},
    );
    if (_activeSession.currentSession != null) {
      final apply = ApplyMoveUseCase(_activeSession, _savedGames, _owner);
      _followUpMove = await apply.execute(const FakeMove(FakeCoord(0, 0)));
    }
  }

  /// Attempts to leave the active game.
  Future<void> whenLeaving({int activeScore = 0, bool isEnded = false}) async {
    await _owner.resolve();
    final coordinator = _build();
    if (_leaveWarnedScore case final warnedScore?) {
      await coordinator.leave(
        active: _snapshotWith(score: warnedScore, isEnded: isEnded),
        leaveGame: () async =>
            _leaveFails ? const Left(PersistenceFailure()) : const Right(()),
        discardGame: _hasDiscardCommand
            ? () async => _discardFails
                  ? const Left(PersistenceFailure())
                  : const Right(())
            : null,
      );
      _leaveCalls = 0;
      _discardCalls = 0;
    }
    _leaveOutcome = await coordinator.leave(
      active: _snapshotWith(score: activeScore, isEnded: isEnded),
      leaveGame: () async {
        _leaveCalls++;
        return _leaveFails ? const Left(PersistenceFailure()) : const Right(());
      },
      discardGame: _hasDiscardCommand
          ? () async {
              _discardCalls++;
              return _discardFails
                  ? const Left(PersistenceFailure())
                  : const Right(());
            }
          : null,
      isStillActive: () => _sessionActive,
    );
  }

  GameSnapshot<FakeCoord, FakeState> _snapshotWith({
    required int score,
    required bool isEnded,
  }) {
    final snapshot = _activeSession.snapshot;
    return GameSnapshot<FakeCoord, FakeState>(
      state: FakeState(BoardMother.empty(width: 4), score: score),
      phase: snapshot?.phase ?? const PlayingPhase(),
      canPause: snapshot?.canPause ?? true,
      canResume: snapshot?.canResume ?? false,
      canContinue: snapshot?.canContinue ?? false,
      canEndRescue: snapshot?.canEndRescue ?? false,
      isEnded: isEnded,
      canUndo: snapshot?.canUndo,
      canRedo: snapshot?.canRedo,
      undoSteps: snapshot?.undoSteps ?? 0,
      powersUsed: snapshot?.powersUsed ?? 0,
      supportsPowers: snapshot?.supportsPowers ?? false,
      levelId: snapshot?.levelId,
      awaitingPayment: snapshot?.awaitingPayment ?? false,
      activeTime: snapshot?.activeTime,
      token: snapshot?.token ?? 1,
    );
  }

  /// Resets the warn-once flag as on resume.
  void whenResettingLeaveWarning() {
    _build().resetLeaveWarning();
  }

  /// Asserts that start succeeded and the saved record was updated to [score].
  void thenStartSucceededAndSavedRecordIs(int score) {
    expect(_startOutcome, isA<GameStarted<FakeCoord, FakeState>>());
    expect(
      _progress.savedAt(ProfileId.guest, _game),
      ProgressMother.record(score: score, at: _clock.now()),
    );
  }

  /// Asserts that replacement succeeded.
  void thenReplaceSucceeded() {
    expect(_replaceOutcome, isA<GameReplaced<FakeCoord, FakeState>>());
  }

  /// Asserts that replacement failed with [failure].
  void thenReplaceFailedWith(AppFailure failure) {
    expect(
      _replaceOutcome,
      isA<GameReplaceFailed<FakeCoord, FakeState>>().having(
        (e) => e.failure,
        'failure',
        failure,
      ),
    );
  }

  /// Asserts that the active session remained intact and accepted a follow-up move.
  void thenCurrentGameRemainedPlayable() {
    expect(_activeSession.snapshot, isNotNull);
    expect(
      _followUpMove,
      isA<Right<AppFailure, GameTurnOutcome<FakeCoord, FakeState>>>(),
    );
  }

  /// Asserts that leaving succeeded.
  void thenLeaveSucceeded() {
    expect(_leaveOutcome, isA<GameLeft>());
  }

  /// Asserts that leaving was cancelled before running commands.
  void thenLeaveWasCancelled() {
    expect(_leaveOutcome, isA<GameLeaveCancelled>());
  }

  /// Asserts that leaving was blocked by [failure].
  void thenLeaveWasBlockedBy(AppFailure failure) {
    expect(
      _leaveOutcome,
      isA<GameLeaveBlocked>().having((e) => e.failure, 'failure', failure),
    );
  }

  /// Asserts how many times `leaveGame` was invoked.
  void thenLeaveWasCalled(int count) {
    expect(_leaveCalls, count);
  }

  /// Asserts how many times discard was invoked.
  void thenDiscardWasCalled(int count) {
    expect(_discardCalls, count);
  }
}

final class _FailingService<TCommand, TResult>
    implements ICommandService<TCommand, TResult> {
  const _FailingService(this.exception);

  final Object exception;

  @override
  Future<Either<AppFailure, TResult>> execute(TCommand command) =>
      Future.error(exception);
}

final class _FailingStartOnNew
    implements
        ICommandService<StartOptions, GameSnapshot<FakeCoord, FakeState>> {
  const _FailingStartOnNew(this._inner);

  final ICommandService<StartOptions, GameSnapshot<FakeCoord, FakeState>>
  _inner;

  @override
  Future<Either<AppFailure, GameSnapshot<FakeCoord, FakeState>>> execute(
    StartOptions command,
  ) {
    if (command is StartNew) {
      return Future.error(const PersistenceException());
    }
    return _inner.execute(command);
  }
}
