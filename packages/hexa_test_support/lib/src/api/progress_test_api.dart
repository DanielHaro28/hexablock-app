import 'package:hexa_application/hexa_application.dart';
import 'package:hexa_engine/hexa_engine.dart';
import 'package:test/test.dart';

import '../application/either_values.dart';
import '../application/fake_profile_repository.dart';
import '../application/fake_progress_repository.dart';
import '../application/fake_unit_of_work.dart';
import '../engine/fake_clock.dart';
import '../mothers/profile_mother.dart';
import '../mothers/progress_mother.dart';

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
  Future<void> whenAScoreIsSaved(int score) =>
      _save(HighScoreResult(_game, score));

  /// Two games end at the same time, with [first] and [second] points,
  /// and neither save waits for the other.
  Future<void> whenTwoScoresAreSavedAtOnce(int first, int second) async {
    final saveProgress = _saveProgress();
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
  }) => _save(
    LevelCompletedResult(
      _game,
      levelId: levelId,
      moves: moves,
      stars: stars,
      timeMs: timeMs,
      score: score,
      model: const _StarsTimeMovesModel(),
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

  /// The active profile still has [progress], the very one it had: nothing
  /// rewrote it, not even with an equal value.
  void thenTheSavedProgressIsUntouched(VariantProgress progress) {
    expect(_progress.savedAt(_active, _game), same(progress));
  }

  /// [score] is the new record of the active profile, dated now: it was
  /// both kept and saved.
  void thenTheNewRecordIs(int score) {
    final record = ProgressMother.record(score: score, at: _clock.now());
    thenTheKeptProgressIs(record);
    thenTheActiveProfileHas(record);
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

  /// Every unit of work ended normally, so the database kept what each one
  /// wrote (D-158).
  void thenTheUnitOfWorkIsKept() {
    expect(_unitOfWork.failed, 0);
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

  SaveProgressUseCase _saveProgress() =>
      SaveProgressUseCase(_progress, _profiles, _clock, _unitOfWork);

  Future<void> _save(GameResult result) async {
    try {
      _kept = await _saveProgress().execute(result).right;
    } on Object catch (error) {
      _error = error;
    }
  }

  void _expectNoError() {
    expect(_error, isNull, reason: 'saving the progress threw $_error');
  }
}

/// Compares level attempts by stars (more is better), then time and then
/// moves (fewer is better).
final class _StarsTimeMovesModel implements IProgressModel<LevelAttempt> {
  const _StarsTimeMovesModel();

  @override
  int compare(LevelAttempt a, LevelAttempt b) {
    final stars = (b.stars ?? 0).compareTo(a.stars ?? 0);
    if (stars != 0) return stars;
    final time = (a.timeMs ?? 0).compareTo(b.timeMs ?? 0);
    if (time != 0) return time;
    return a.moves.compareTo(b.moves);
  }
}
