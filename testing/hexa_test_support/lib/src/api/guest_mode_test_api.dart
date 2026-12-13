import 'package:hexa_application/hexa_application.dart';
import 'package:hexa_engine/hexa_engine.dart';
import 'package:test/test.dart';

import '../application/either_values.dart';
import '../application/fake_delay.dart';
import '../application/fake_level_repository.dart';
import '../application/fake_logger.dart';
import '../application/fake_metrics.dart';
import '../application/fake_profile_repository.dart';
import '../application/fake_progress_repository.dart';
import '../application/fake_saved_game_repository.dart';
import '../application/fake_unit_of_work.dart';
import '../application/in_memory_session_store.dart';
import '../engine/fake_cell.dart';
import '../engine/fake_clock.dart';
import '../engine/fake_coord.dart';
import '../engine/fake_rules.dart';
import '../engine/fake_variant_family.dart';
import '../mothers/level_mother.dart';
import '../mothers/profile_mother.dart';
import '../mothers/progress_mother.dart';

/// Guest mode across the generic layer-2 use cases and aspects, as a test
/// sees it (D-176, ESTRATEGIA-PRUEBAS §5.1, RN-COM-81, RN-COM-107).
///
/// A test only says what happens: `given…` sets the levels or saved guest
/// progress, `when…` runs the game, progress, level or sync use cases with an
/// empty [InMemorySessionStore] (no account signed in), and `then…` checks
/// what is visible from outside. Every use case is wrapped with [AspectChain]
/// matching ARQ-03 §5.3.
final class GuestModeTestApi {
  static const _game = GameKey(LevelMother.gameId, LevelMother.topology);

  final _clock = FakeClock(startDate: ProgressMother.now);
  final _logger = FakeLogger();
  final _metrics = FakeMetrics();
  late final _delay = FakeDelay(_clock);
  final _sessions = InMemorySessionStore();
  final _profiles = FakeProfileRepository(
    guestCreatedAt: ProfileMother.createdAt,
  );
  final _progress = FakeProgressRepository();
  final _unitOfWork = FakeUnitOfWork();
  final _savedGames = FakeSavedGameRepository<FakeState>();
  final _syncService = _FakeSyncService();

  List<LevelDefinition> _levels = const [];
  bool _acted = false;
  Either<AppFailure, RejectionReason?>? _preview;
  Either<AppFailure, MoveResult<FakeCoord, FakeState>>? _moveResult;
  VariantProgress? _progressRead;
  List<LevelSummary>? _levelsLoaded;
  Either<AppFailure, String>? _syncResult;

  late final _chain = AspectChain(
    _logger,
    _metrics,
    _clock,
    verbose: false,
    delay: _delay,
    sessions: _sessions,
  );

  /// The game has [levels] available in the repository.
  GuestModeTestApi givenTheLevels(List<LevelDefinition> levels) {
    _beforeTheWhen('givenTheLevels');
    _levels = levels;
    return this;
  }

  /// Without a session, the guest starts a game, previews a move on [cell]
  /// and plays it (RN-COM-81).
  Future<void> whenTheGuestStartsAndPlaysMove(int cell) async {
    _beginWhen('whenTheGuestStartsAndPlaysMove');
    final owner = GameOwner(_profiles, _game);
    final activeSession =
        ActiveGameSession<FakeCoord, FakeCell, FakeMove, FakeState>();
    addTearDown(activeSession.dispose);
    final start = _chain.wrap(
      StartGameUseCase(FakeVariantFamily(), _savedGames, owner, activeSession),
      name: 'StartGame',
      measured: true,
    );
    await start.execute(StartNew(NewGameOptions(seed: 1))).right;

    final checkMove = _chain.wrap(
      CheckMoveUseCase(activeSession),
      name: 'CheckMove',
      logged: false,
      budget: AspectChain.frameBudget,
    );
    final applyMove = _chain.wrap(
      ApplyMoveUseCase(activeSession, _savedGames, owner),
      name: 'ApplyMove',
      budget: AspectChain.frameBudget,
    );

    final move = FakeMove(FakeCoord(cell, 0));
    _preview = await checkMove.execute(move);
    _moveResult = (await applyMove.execute(move)).map((turn) => turn.move);
  }

  /// Without a session, the guest saves a record of [score] and reads it back
  /// (RN-COM-81).
  Future<void> whenTheGuestSavesAndReadsRecord(int score) async {
    _beginWhen('whenTheGuestSavesAndReadsRecord');
    await (await _saveProgress()).execute(HighScoreResult(_game, score)).right;
    _progressRead = await _getProgress().execute(_game).right;
  }

  /// Without a session, the guest completes [levelId] and loads the level
  /// selection (RN-COM-81).
  Future<void> whenTheGuestCompletesLevelAndLoadsLevels(
    String levelId, {
    required int moves,
    int? stars,
    int? timeMs,
    int? score,
  }) async {
    _beginWhen('whenTheGuestCompletesLevelAndLoadsLevels');
    await (await _saveProgress())
        .execute(
          LevelCompletedResult(
            _game,
            levelId: levelId,
            moves: moves,
            stars: stars,
            timeMs: timeMs,
            score: score,
            model: const _FewestMovesModel(),
          ),
        )
        .right;
    final loadLevels = _chain.wrap(
      LoadLevelsUseCase(
        FakeLevelRepository(bundled: _levels),
        _progress,
        _profiles,
      ),
      name: 'LoadLevels',
    );
    _levelsLoaded = await loadLevels.execute(_game).right;
  }

  /// The guest triggers a sync, which requires a valid account session
  /// (ARQ-03 §5.3, RN-COM-107).
  Future<void> whenTheGuestTriesToSync() async {
    _beginWhen('whenTheGuestTriesToSync');
    await _trySync();
  }

  /// The guest saves a record of [score] locally and then triggers a sync
  /// (RN-COM-81, RN-COM-107).
  Future<void> whenTheGuestSavesRecordThenTriesToSync(int score) async {
    _beginWhen('whenTheGuestSavesRecordThenTriesToSync');
    await (await _saveProgress()).execute(HighScoreResult(_game, score)).right;
    await _trySync();
  }

  Future<void> _trySync() async {
    final sync = _chain.wrap(
      _syncService,
      name: 'SyncProgress',
      requiresSession: true,
      retry: const NetworkRetryPolicy(),
    );
    _syncResult = await sync.execute(());
  }

  /// The move preview succeeded with no rejection.
  void thenThePreviewWasValid() {
    expect(_preview, const Right<AppFailure, RejectionReason?>(null));
  }

  /// The move was accepted by the engine.
  void thenTheMoveWasAccepted() {
    expect(
      _moveResult,
      isA<Right<AppFailure, MoveResult<FakeCoord, FakeState>>>().having(
        (either) => either.value,
        'move',
        isA<AcceptedMove<FakeCoord, FakeState>>(),
      ),
    );
  }

  /// The record read back has [score] dated at the clock's current time.
  void thenTheRecordReadIs(int score) {
    expect(
      _progressRead,
      ProgressMother.record(score: score, at: _clock.now()),
    );
  }

  /// [progress] is stored under [ProfileId.guest].
  void thenTheGuestProgressIs(VariantProgress progress) {
    expect(_progress.savedAt(ProfileId.guest, _game), progress);
  }

  /// The level [id] in the loaded list has [status].
  void thenTheLevelStatusIs(String id, LevelStatus status) {
    final list = _levelsLoaded ?? fail('No when… loaded levels');
    final found = list.firstWhere(
      (summary) => summary.level.id == id,
      orElse: () => fail('level $id is not in the list'),
    );
    expect(found.status, status);
  }

  /// Sync was rejected by the session aspect without calling the sync service
  /// (D-40, D-175, RN-COM-107).
  void thenSyncWasBlockedWithoutRunning() {
    expect(
      _syncResult,
      const Left<AppFailure, String>(SessionFailure(expired: false)),
    );
    expect(_syncService.ran, isFalse);
    final skipped = _logger.entries.where(
      (entry) => entry.message == 'SyncProgress skipped',
    );
    expect(skipped, hasLength(1));
    expect(skipped.single.level, LogLevel.warning);
  }

  Future<ICommandService<GameResult, VariantProgress>> _saveProgress() async {
    final owner = GameOwner(_profiles, _game);
    await owner.resolve();
    return _chain.wrap(
      SaveProgressUseCase(_progress, owner, _clock, _unitOfWork),
      name: 'SaveProgress',
    );
  }

  ICommandService<GameKey, VariantProgress?> _getProgress() => _chain.wrap(
    GetProgressUseCase(_progress, _profiles),
    name: 'GetProgress',
  );

  void _beginWhen(String name) {
    _beforeTheWhen(name);
    _acted = true;
  }

  void _beforeTheWhen(String name) {
    if (_acted) {
      throw StateError('$name: a test has a single when… (Khorikov, p. 43-44)');
    }
  }
}

final class _FakeSyncService implements ICommandService<(), String> {
  bool ran = false;

  @override
  Future<Either<AppFailure, String>> execute(() command) async {
    ran = true;
    return const Right('synced');
  }
}

final class _FewestMovesModel implements IProgressModel<LevelAttempt> {
  const _FewestMovesModel();

  @override
  int compare(LevelAttempt a, LevelAttempt b) => a.moves.compareTo(b.moves);
}
