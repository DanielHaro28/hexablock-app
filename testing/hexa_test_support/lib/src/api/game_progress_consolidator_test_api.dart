import 'package:hexa_application/hexa_application.dart';
import 'package:hexa_engine/hexa_engine.dart';
import 'package:test/test.dart';

import '../application/fake_logger.dart';
import '../application/fake_profile_repository.dart';
import '../application/fake_progress_repository.dart';
import '../application/fake_unit_of_work.dart';
import '../engine/fake_clock.dart';
import '../engine/fake_coord.dart';
import '../engine/fake_rules.dart';
import '../mothers/board_mother.dart';
import '../mothers/profile_mother.dart';
import '../mothers/progress_mother.dart';

/// Testing API for [GameProgressConsolidator] (D-176, T-38).
final class GameProgressConsolidatorTestApi {
  static const _game = GameKey('fake-game', 'fake-shape');

  final FakeProgressRepository _progress = FakeProgressRepository();
  final FakeProfileRepository _profiles = FakeProfileRepository(
    guestCreatedAt: ProfileMother.createdAt,
  );
  final FakeClock _clock = FakeClock(startDate: ProgressMother.now);
  final FakeUnitOfWork _unit = FakeUnitOfWork();
  late final GameOwner _owner = GameOwner(_profiles, _game);

  bool _keepsRecord = true;
  bool _playedByLevels = false;
  String _levelId = 'level-1';
  int _moves = 1;
  bool _readInitialFirst = false;
  ({int score, VariantProgress? receipt, String? completedLevelId})?
  _priorEnding;

  GameProgressConsolidator<FakeCoord, FakeState>? _consolidator;
  AppFailure? _lastFailure;
  bool? _lastChanged;

  /// Configures the consolidator for a high-score game with an optional saved
  /// [record].
  GameProgressConsolidatorTestApi givenARecordGame({int? record}) {
    _keepsRecord = true;
    _playedByLevels = false;
    if (record != null) {
      _progress.save(
        ProfileId.guest,
        _game,
        ProgressMother.record(score: record, at: _clock.now()),
      );
    }
    return this;
  }

  /// Configures the consolidator for a level-based game.
  GameProgressConsolidatorTestApi givenALevelGame({
    String levelId = 'level-1',
    int moves = 1,
  }) {
    _keepsRecord = false;
    _playedByLevels = true;
    _levelId = levelId;
    _moves = moves;
    return this;
  }

  /// Makes reading progress fail with [PersistenceException].
  GameProgressConsolidatorTestApi givenReadingProgressFails() {
    _progress.failLoads();
    return this;
  }

  /// Makes saving progress fail with [PersistenceException].
  GameProgressConsolidatorTestApi givenSavingProgressFails() {
    _progress.failSaves();
    return this;
  }

  /// Reads the initial record before the `when*` action runs.
  GameProgressConsolidatorTestApi givenInitialRecordWasRead() {
    _readInitialFirst = true;
    return this;
  }

  /// Applies an ending before the `when*` action runs.
  GameProgressConsolidatorTestApi givenEndingWasApplied({
    required int score,
    VariantProgress? receipt,
    String? completedLevelId,
  }) {
    _priorEnding = (
      score: score,
      receipt: receipt,
      completedLevelId: completedLevelId,
    );
    return this;
  }

  GameProgressConsolidator<FakeCoord, FakeState> _build() {
    if (_consolidator != null) return _consolidator!;
    final getProgress = ExceptionAspect(
      GetProgressUseCase(_progress, _profiles, owner: _owner),
      FakeLogger(),
      name: 'consolidator-test-get',
    );
    final saveProgress = ExceptionAspect(
      SaveProgressUseCase(_progress, _owner, _clock, _unit),
      FakeLogger(),
      name: 'consolidator-test-save',
    );
    return _consolidator = GameProgressConsolidator<FakeCoord, FakeState>(
      record: _keepsRecord
          ? RecordUseCases(
              game: _game,
              getProgress: getProgress,
              saveProgress: saveProgress,
            )
          : null,
      level: _playedByLevels
          ? LevelProgressUseCases<FakeState>(
              resultOf: (won, _) => LevelCompletedResult(
                _game,
                levelId: _levelId,
                moves: _moves,
                score: won.score,
                model: const _FewestMovesModel(),
              ),
              saveProgress: saveProgress,
            )
          : null,
    );
  }

  Future<void> _preparePriors() async {
    final consolidator = _build();
    if (_readInitialFirst) {
      await _owner.resolve();
      await consolidator.readInitialRecord();
    }
    if (_priorEnding case final ending?) {
      consolidator.applyEnding(
        ending: FakeState(BoardMother.empty(width: 2), score: ending.score),
        receipt: ending.receipt,
        completedLevelId: ending.completedLevelId,
      );
    }
  }

  /// Reads the initial record.
  Future<void> whenReadingInitialRecord() async {
    await _owner.resolve();
    _lastFailure = await _build().readInitialRecord();
  }

  /// Applies an ending score with optional [completionFailure] and [receipt].
  Future<void> whenApplyingEnding({
    required int score,
    AppFailure? completionFailure,
    VariantProgress? receipt,
    String? completedLevelId,
  }) async {
    await _preparePriors();
    _build().applyEnding(
      ending: FakeState(BoardMother.empty(width: 2), score: score),
      completionFailure: completionFailure,
      receipt: receipt,
      completedLevelId: completedLevelId,
    );
  }

  /// Consolidates a high-score record after the game ends.
  Future<void> whenConsolidatingRecordAfterEnd({
    required int score,
    int powersUsed = 0,
  }) async {
    await _preparePriors();
    await _owner.resolve();
    final snapshot = _snapshotWith(score: score, powersUsed: powersUsed);
    final outcome = await _build().consolidateRecordAfterEnd(snapshot);
    _lastChanged = outcome.changed;
    _lastFailure = outcome.failure;
  }

  /// Consolidates a won level after the game ends.
  Future<void> whenConsolidatingLevelAfterWin({
    required int score,
    int powersUsed = 0,
  }) async {
    await _preparePriors();
    await _owner.resolve();
    final snapshot = _snapshotWith(score: score, powersUsed: powersUsed);
    final outcome = await _build().consolidateLevelAfterWin(snapshot);
    _lastChanged = outcome.changed;
    _lastFailure = outcome.failure;
  }

  /// Resets per-session progress markers.
  Future<void> whenResettingSessionProgress() async {
    await _preparePriors();
    _build().resetSessionProgress();
  }

  GameSnapshot<FakeCoord, FakeState> _snapshotWith({
    required int score,
    required int powersUsed,
  }) => GameSnapshot<FakeCoord, FakeState>(
    state: FakeState(BoardMother.empty(width: 2), score: score),
    phase: const GameOverPhase(),
    canPause: false,
    canResume: false,
    canContinue: false,
    canEndRescue: false,
    isEnded: true,
    canUndo: null,
    canRedo: null,
    undoSteps: 0,
    powersUsed: powersUsed,
    supportsPowers: false,
    levelId: _playedByLevels ? _levelId : null,
    awaitingPayment: false,
    activeTime: null,
    token: 1,
  );

  /// Asserts the current [GameProgressState].
  void thenProgressStateIs({
    int? record,
    bool recordKnown = true,
    bool newRecord = false,
    LevelAttempt? bestAttempt,
  }) {
    expect(
      _build().state,
      GameProgressState(
        record: record,
        recordKnown: recordKnown,
        newRecord: newRecord,
        bestAttempt: bestAttempt,
      ),
    );
  }

  /// Asserts whether the last consolidation reported a visible change.
  void thenChangedIs(bool expected) {
    expect(_lastChanged, expected);
  }

  /// Asserts the last returned failure.
  void thenLastFailureIs(AppFailure? expected) {
    expect(_lastFailure, expected);
  }
}

final class _FewestMovesModel implements IProgressModel<LevelAttempt> {
  const _FewestMovesModel();

  @override
  int compare(LevelAttempt a, LevelAttempt b) => a.moves.compareTo(b.moves);
}
