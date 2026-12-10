import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:hexa_application/hexa_application.dart';
import 'package:hexa_engine/hexa_engine.dart';
import 'package:hexa_test_support/hexa_test_support.dart';
import 'package:hexablock_app/adapters/presentation/home/home_cubit.dart';
import 'package:hexablock_app/adapters/presentation/home/home_state.dart';

/// A progress repository that cannot read, as a broken local database.
final class _UnreadableProgress implements IProgressRepository {
  const _UnreadableProgress();

  @override
  Future<VariantProgress?> load(ProfileId profile, GameKey game) =>
      Future.error(StateError('the database cannot be read'));

  @override
  Future<Map<GameKey, VariantProgress>> all(ProfileId profile) =>
      Future.error(StateError('the database cannot be read'));

  @override
  Future<void> save(
    ProfileId profile,
    GameKey game,
    VariantProgress progress,
  ) => Future.error(StateError('the database cannot be written'));

  @override
  Future<void> remove(ProfileId profile, GameKey game) =>
      Future.error(StateError('the database cannot be written'));
}

/// A check for saved games that fails, as a broken local database.
final class _UnreadableSavedGames implements ICommandService<GameKey, bool> {
  const _UnreadableSavedGames();

  @override
  Future<Either<AppFailure, bool>> execute(GameKey command) =>
      Future.error(StateError('the database cannot be read'));
}

/// A step that a `given…` runs, before the `when…`.
typedef _Step = FutureOr<void> Function(HomeCubit cubit);

/// The presenter of the home screen as a test sees it (D-176,
/// ESTRATEGIA-PRUEBAS §5.1).
///
/// A test only says what happens: `given…` sets the saved progress and
/// returns this API so the calls chain; a single `when…` creates the
/// presenter or loads it; and `then…` checks what the cards would say. This
/// class builds the presenter, the use case with its aspect and the doubles
/// (D-56), as the composition root does, so a constructor that changes is
/// fixed here and in no test (Martin, cap. 28, p. 252).
///
/// The home has two games on one cell shape: [endless] keeps a record and
/// [byLevels] is played by levels. Every `then…` checks the last state the
/// presenter shows, so a test does not depend on how many states it emits
/// on the way (Khorikov, p. 37).
final class HomeCubitTestApi {
  /// A game without levels, on [shape].
  static const endless = 'fake-endless';

  /// A game played by levels, on [shape].
  static const byLevels = 'fake-levels';

  /// The cell shape the cards ask about.
  static const shape = 'fake-shape';

  final _repository = FakeProgressRepository();
  bool _unreadable = false;
  final _savedGames = FakeSavedGameRepository<Object>();
  bool _savedGamesUnreadable = false;
  final _profiles = FakeProfileRepository();
  final _levels = FakeLevelRepository(
    bundled: [LevelMother.level(game: byLevels, shape: shape)],
  );
  final _steps = <_Step>[];

  HomeCubit? _cubit;

  /// The guest has a record of [score] in [game].
  HomeCubitTestApi givenARecordOf(int score, {String game = endless}) {
    _repository.save(
      ProfileId.guest,
      GameKey(game, shape),
      ProgressMother.record(score: score),
    );
    return this;
  }

  /// The guest has a record of [score] in [game] on another cell shape.
  HomeCubitTestApi givenARecordOnAnotherShape(int score) {
    _repository.save(
      ProfileId.guest,
      const GameKey(endless, 'other-shape'),
      ProgressMother.record(score: score),
    );
    return this;
  }

  /// The guest has completed levels in [game] (HF-01, HS-01).
  HomeCubitTestApi givenCompletedLevelsIn(String game) {
    _repository.save(
      ProfileId.guest,
      GameKey(game, shape),
      ProgressMother.levels({'level-1': ProgressMother.attempt()}),
    );
    return this;
  }

  /// The device cannot read the progress (RNF-35).
  HomeCubitTestApi givenTheProgressCannotBeRead() {
    _unreadable = true;
    return this;
  }

  /// The guest left [game] unfinished (RN-COM-33).
  HomeCubitTestApi givenASavedGameOf(String game) {
    _savedGames.scheduleSave(
      SavedGameKey(ProfileId.guest, GameKey(game, shape)),
      const SavedGame(Object()),
    );
    return this;
  }

  /// An account signed in, so it is the active profile (D-243).
  HomeCubitTestApi givenAnAccountSignedIn() {
    _profiles.keep(ProfileMother.account());
    return this;
  }

  /// The device cannot tell whether there are saved games (RNF-35).
  HomeCubitTestApi givenTheSavedGamesCannotBeRead() {
    _savedGamesUnreadable = true;
    return this;
  }

  /// The game played by levels has none for the cell shape (RN-TOP-34).
  HomeCubitTestApi givenNoLevelsForTheShape() {
    _levels.withdraw('lvl-001');
    return this;
  }

  /// The device cannot read the levels (RNF-35).
  HomeCubitTestApi givenTheLevelsCannotBeRead() {
    _levels.fails = true;
    return this;
  }

  /// The home was already loaded once, before the test's action.
  HomeCubitTestApi givenTheHomeWasLoaded() {
    _steps.add((cubit) => cubit.load());
    return this;
  }

  /// A game left a record of [score] while the player was away.
  HomeCubitTestApi givenARecordWasSavedMeanwhile(int score) {
    _steps.add(
      (_) => _repository.save(
        ProfileId.guest,
        const GameKey(endless, shape),
        ProgressMother.record(score: score),
      ),
    );
    return this;
  }

  /// The presenter is created and has not read anything yet.
  Future<void> whenTheHomeIsCreated() async {
    _build();
  }

  /// The home reads the progress of every game.
  Future<void> whenTheHomeLoads() async {
    final cubit = _build();
    for (final step in _steps) {
      await step(cubit);
    }
    await cubit.load();
  }

  /// The cards are still waiting for the progress.
  void thenTheHomeIsLoading() {
    expect(_state, const HomeLoading());
  }

  /// The footers of the two games are [endlessCard] and [levelsCard].
  void thenTheCardsShow(HomeCardStatus endlessCard, HomeCardStatus levelsCard) {
    expect(_state, HomeReady({endless: endlessCard, byLevels: levelsCard}));
  }

  HomeCubit _build() {
    final progress = _unreadable ? const _UnreadableProgress() : _repository;
    final cubit = HomeCubit(
      gameIds: const [endless, byLevels],
      loadShape: () async => shape,
      gamesWithLevels: const {byLevels},
      loadLevels: ExceptionAspect(
        LoadLevelsUseCase(_levels, progress, _profiles),
        FakeLogger(),
        name: 'test',
      ),
      hasSavedGame: ExceptionAspect(
        _savedGamesUnreadable
            ? const _UnreadableSavedGames()
            : HasSavedGameUseCase(_savedGames, _profiles),
        FakeLogger(),
        name: 'test',
      ),
      getProgress: ExceptionAspect(
        GetProgressUseCase(progress, _profiles),
        FakeLogger(),
        name: 'test',
      ),
    );
    addTearDown(cubit.close);
    return _cubit = cubit;
  }

  HomeState get _state => _cubit!.state;
}
