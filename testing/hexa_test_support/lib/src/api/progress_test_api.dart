import 'package:hexa_application/hexa_application.dart';
import 'package:test/test.dart';

import '../application/either_values.dart';
import '../application/fake_economy_files.dart';
import '../application/fake_level_repository.dart';
import '../application/fake_profile_repository.dart';
import '../application/fake_progress_repository.dart';
import '../application/fake_spend_ledger_repository.dart';
import '../application/fake_unit_of_work.dart';
import '../application/fake_wallet_snapshot_repository.dart';
import '../engine/fake_clock.dart';
import '../mothers/economy_mother.dart';
import '../mothers/level_mother.dart';
import '../mothers/profile_mother.dart';
import '../mothers/progress_mother.dart';
import '../mothers/shop_mother.dart';

/// Reading and saving the progress as a test sees it (D-176,
/// ESTRATEGIA-PRUEBAS §5.1).
///
/// A test only says what happens: `given…` sets the saved progress, the
/// active profile and the time, and returns this API so the calls chain;
/// `when…` reads or saves; `then…` checks what was read, kept or saved. This
/// class builds the use cases and their doubles (D-56), so a constructor
/// that changes is fixed here and in no test (Martin, cap. 28, p. 252).
///
/// Everything happens in one game and cell shape; the clock reads
/// [ProgressMother.now] until a test moves it. The guest is the active
/// profile until [givenAnActiveAccount].
final class ProgressTestApi {
  static const _game = GameKey('fake-game', 'fake-shape');
  static const _otherShape = GameKey('fake-game', 'other-shape');
  static const _otherProfile = ProfileId('someone');

  final _saved = <(ProfileId, GameKey), VariantProgress>{};
  Profile? _account;
  FakeClock _clock = FakeClock(startDate: ProgressMother.now);

  // Built on the first `when…` or `then…`, once every `given…` ran.
  FakeProgressRepository? _builtProgress;
  FakeProfileRepository? _builtProfiles;
  final _unitOfWork = FakeUnitOfWork();

  FakeProgressRepository get _progress =>
      _builtProgress ??= FakeProgressRepository(_saved);

  FakeProfileRepository get _profiles =>
      _builtProfiles ??= FakeProfileRepository(
        guestCreatedAt: ProfileMother.createdAt,
        active: _account,
      );

  GameOwner? _startedOwner;

  /// The guest starts a game, then an account becomes active.
  ProgressTestApi givenTheGuestStartedBeforeSwitchingAccount() {
    _account = ProfileMother.account();
    return this;
  }

  Future<void> _startBeforeSwitch() async {
    _profiles.activateTheGuest();
    _startedOwner = GameOwner(_profiles, _game);
    await _startedOwner!.resolve();
    _profiles.keep(_account!);
  }

  Future<void> whenTheStartedGamesScoreIsSaved(int score) async {
    await _startBeforeSwitch();
    await _save(HighScoreResult(_game, score));
  }

  Future<void> whenTheStartedGamesLevelIsSaved() async {
    await _startBeforeSwitch();
    await whenALevelIsCompleted('level-1', moves: 5, stars: 3);
  }

  void thenOnlyTheGuestHasProgress() {
    _expectNoError();
    expect(_progress.savedAt(ProfileId.guest, _game), _kept);
    expect(_kept, isNotNull);
    expect(_progress.savedAt(_active, _game), isNull);
    expect(_progress.isQueued(_active, _game), isFalse);
  }

  /// Honey earned from the result belongs to its starting profile.
  Future<void> thenOnlyTheStartingGuestEarnedHoney() async {
    final reward = _kept is HighScoreProgress
        ? RecordReward(divisor: 10, cap: 100)
        : LevelReward(perLevel: 10, perStar: 5);
    final wallet = GetWalletUseCase(
      _profiles,
      _progress,
      FakeLevelRepository(
        bundled: [
          LevelMother.level(
            id: 'level-1',
            game: _game.gameId,
            shape: _game.topologyId,
          ),
        ],
      ),
      FakeSpendLedgerRepository({}),
      FakeWalletSnapshotRepository({}),
      FakeEconomyConfig(
        EconomyMother.config(
          startingGift: 0,
          rewards: {_game.gameId: reward},
          achievements: [],
        ),
      ),
      FakeShopCatalog(ShopMother.catalog()),
    );
    expect((await wallet.forProfile(ProfileId.guest)).earned, greaterThan(0));
    expect((await wallet.forProfile(_active)).earned, 0);
  }

  VariantProgress? _read;
  VariantProgress? _kept;
  Object? _error;

  /// The guest has [progress] in the game.
  ProgressTestApi givenTheGuestHas(VariantProgress progress) =>
      _givenSaved(ProfileId.guest, _game, progress);

  /// The guest has [progress] in the same game on another cell shape.
  ProgressTestApi givenTheGuestHasOnAnotherShape(VariantProgress progress) =>
      _givenSaved(ProfileId.guest, _otherShape, progress);

  /// Another profile of the device has [progress] in the game.
  ProgressTestApi givenAnotherProfileHas(VariantProgress progress) =>
      _givenSaved(_otherProfile, _game, progress);

  /// An account is signed in and active (RN-COM-80); it has [progress] in
  /// the game, if any.
  ProgressTestApi givenAnActiveAccount({VariantProgress? progress}) {
    _beforeTheFirstWhen('givenAnActiveAccount');
    final account = _account = ProfileMother.account();
    if (progress != null) _givenSaved(account.id, _game, progress);
    return this;
  }

  /// The clock reads [time].
  ProgressTestApi givenTheTimeIs(DateTime time) {
    _clock = FakeClock(startDate: time);
    return this;
  }

  /// [duration] passes on the clock.
  ProgressTestApi givenTimePasses(Duration duration) {
    _clock.advance(duration);
    return this;
  }

  /// The game screen reads the progress of the active profile.
  Future<void> whenTheProgressIsRead() async {
    _read = await GetProgressUseCase(_progress, _profiles).execute(_game).right;
  }

  /// A game ends with [score] points.
  Future<void> whenAScoreIsSaved(int score, {int powersUsed = 0}) =>
      _save(HighScoreResult(_game, score, powersUsed: powersUsed));

  /// Two games end at the same time, with [first] and [second] points,
  /// and neither save waits for the other.
  Future<void> whenTwoScoresAreSavedAtOnce(int first, int second) async {
    final saveProgress = await _saveProgress();
    await Future.wait([
      saveProgress.execute(HighScoreResult(_game, first)),
      saveProgress.execute(HighScoreResult(_game, second)),
    ]);
  }

  /// The level [levelId] is completed in [moves] moves, with the stars,
  /// time and score of the variant if it has them. Attempts are compared
  /// by stars (more is better), then time and then moves (fewer is
  /// better).
  Future<void> whenALevelIsCompleted(
    String levelId, {
    required int moves,
    int? stars,
    int? timeMs,
    int? score,
    int powersUsed = 0,
  }) => _save(
    LevelCompletedResult(
      _game,
      levelId: levelId,
      moves: moves,
      stars: stars,
      timeMs: timeMs,
      score: score,
      model: ProgressMother.byStarsTimeMoves,
      powersUsed: powersUsed,
    ),
  );

  /// The progress read is [progress].
  void thenTheProgressReadIs(VariantProgress progress) {
    expect(_read, progress);
  }

  /// No progress was read: there is none for the active profile.
  void thenNoProgressIsRead() {
    expect(_read, isNull);
  }

  /// The use case kept [progress]: the one it saved, or the one that was
  /// already better.
  void thenTheKeptProgressIs(VariantProgress progress) {
    _expectNoError();
    expect(_kept, progress);
  }

  /// The active profile has [progress] saved in the game.
  void thenTheActiveProfileHas(VariantProgress progress) {
    expect(_progress.savedAt(_active, _game), progress);
  }

  /// Nothing of the active profile was queued to sync: the progress was
  /// not rewritten (ARQ-04 §4).
  void thenNothingIsQueuedToSync() {
    _expectNoError();
    expect(_progress.isQueued(_active, _game), isFalse);
  }

  /// [score] is the new record of the active profile, dated now: it was
  /// both kept and saved.
  void thenTheNewRecordIs(int score) {
    final record = ProgressMother.record(score: score, at: _clock.now());
    thenTheKeptProgressIs(record);
    thenTheActiveProfileHas(record);
  }

  /// Both the kept and saved records carry the expected scores.
  void thenTheRecordsAre({required int overall, required int ranked}) {
    _expectNoError();
    for (final record in [_kept, _progress.savedAt(_active, _game)]) {
      expect(
        record,
        isA<HighScoreProgress>()
            .having((value) => value.score, 'overall score', overall)
            .having((value) => value.ranked?.score, 'ranked score', ranked),
      );
    }
  }

  /// The guest still has [progress] in the game.
  void thenTheGuestStillHas(VariantProgress progress) {
    expect(_progress.savedAt(ProfileId.guest, _game), progress);
  }

  /// The guest still has [progress] on the other cell shape.
  void thenTheGuestStillHasOnAnotherShape(VariantProgress progress) {
    expect(_progress.savedAt(ProfileId.guest, _otherShape), progress);
  }

  /// Saving failed because the result and the saved progress have
  /// different shapes (a level against a record, D-45).
  void thenSavingFailsBecauseTheProgressHasAnotherShape() {
    expect(_error, isA<StateError>());
  }

  /// The unit of work ended with an error, so the database undoes what it
  /// wrote (D-158, D-171).
  void thenTheUnitOfWorkIsUndone() {
    expect(_unitOfWork.failed, 1);
  }

  ProfileId get _active => _account?.id ?? ProfileId.guest;

  ProgressTestApi _givenSaved(
    ProfileId profile,
    GameKey game,
    VariantProgress progress,
  ) {
    _beforeTheFirstWhen('a given with saved progress');
    _saved[(profile, game)] = progress;
    return this;
  }

  void _beforeTheFirstWhen(String given) {
    if (_builtProgress != null || _builtProfiles != null) {
      throw StateError('$given must come before the first when or then');
    }
  }

  Future<SaveProgressUseCase> _saveProgress() async {
    final owner = _startedOwner ?? GameOwner(_profiles, _game);
    if (_startedOwner == null) await owner.resolve();
    return SaveProgressUseCase(_progress, owner, _clock, _unitOfWork);
  }

  Future<void> _save(GameResult result) async {
    try {
      _kept = await (await _saveProgress()).execute(result).right;
    } on Object catch (error) {
      _error = error;
    }
  }

  void _expectNoError() {
    expect(_error, isNull, reason: 'saving the progress threw $_error');
  }
}
