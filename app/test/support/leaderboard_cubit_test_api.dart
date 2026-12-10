import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:hexa_application/hexa_application.dart';
import 'package:hexa_test_support/hexa_test_support.dart';
import 'package:hexablock_app/adapters/presentation/leaderboard/leaderboard_cubit.dart';

/// The presenter of the leaderboard as a test sees it (D-176,
/// ESTRATEGIA-PRUEBAS §5.1).
///
/// A test only says what happens: `given…` sets the games, their levels and
/// what the API answers, and returns this API so the calls chain; a single
/// `when…` does what the screen does (open, choose a game or a level,
/// retry); and `then…` checks the last state the screen shows. This class
/// builds the presenter over the real `GetLeaderboardUseCase`, the exception
/// aspect and the caching proxy, as the composition root does (D-212), with
/// hand-written doubles (D-56).
final class LeaderboardCubitTestApi {
  /// The game played without levels, the one the screen opens on.
  static const endlessGame = 'fake-endless';

  /// The game played by levels.
  static const levelGame = LevelMother.gameId;

  final _api = _Rankings();
  final _cache = FakeLeaderboardCache();
  List<LevelDefinition> _levels = const [];
  bool _levelsCannotBeRead = false;
  Completer<void>? _heldLevels;
  LeaderboardCubit? _cubit;
  Object? _error;

  /// The game played by levels has [levels].
  LeaderboardCubitTestApi givenTheLevels(List<LevelDefinition> levels) {
    _levels = levels;
    return this;
  }

  /// The levels cannot be read from the device.
  LeaderboardCubitTestApi givenTheLevelsCannotBeRead() {
    _levelsCannotBeRead = true;
    return this;
  }

  /// The API cannot be reached.
  LeaderboardCubitTestApi givenThereIsNoConnection() {
    _api.offline = true;
    return this;
  }

  /// The device downloaded before the ranking the screen opens on.
  LeaderboardCubitTestApi givenTheRankingWasDownloadedBefore() {
    final query = LeaderboardQuery(
      const GameKey(endlessGame, LevelMother.topology),
    );
    _cache.keep(query, _Rankings.pageOf(query));
    return this;
  }

  /// The screen opens.
  Future<void> whenTheScreenOpens() async {
    await _create().load();
  }

  /// The screen opens and the player chooses the game [gameId].
  Future<void> whenThePlayerChoosesTheGame(String gameId) async {
    final cubit = _create();
    await cubit.load();
    await cubit.selectGame(gameId);
  }

  /// The player opens the game played by levels and chooses the level
  /// [levelId].
  Future<void> whenThePlayerChoosesTheLevel(String levelId) async {
    final cubit = _create();
    await cubit.load();
    await cubit.selectGame(levelGame);
    await cubit.selectLevel(levelId);
  }

  /// The player opens the game played by levels, chooses the level
  /// [levelId] and then goes back to all the levels.
  Future<void> whenThePlayerGoesBackToAllLevelsFrom(String levelId) async {
    final cubit = _create();
    await cubit.load();
    await cubit.selectGame(levelGame);
    await cubit.selectLevel(levelId);
    await cubit.selectLevel(null);
  }

  /// The screen opens without a connection, the connection comes back and
  /// the player taps «Retry».
  Future<void> whenThePlayerRetriesOnceTheConnectionIsBack() async {
    _api.offline = true;
    final cubit = _create();
    await cubit.load();
    _api.offline = false;
    await cubit.load();
  }

  /// The player chooses another game while the first ranking is still on its
  /// way, and the first one arrives last.
  Future<void> whenAnOlderRankingArrivesLast() async {
    final cubit = _create();
    final held = _api.holdNext();
    final first = cubit.load();
    await pumpEventQueue();
    await cubit.selectGame(levelGame);
    held.complete();
    await first;
  }

  /// The player chooses the game played by levels and goes back to the other
  /// one while its levels are still being read.
  Future<void> whenThePlayerChangesGameWhileTheLevelsLoad() async {
    final cubit = _create();
    await cubit.load();
    final held = _heldLevels = Completer<void>();
    final first = cubit.selectGame(levelGame);
    await pumpEventQueue();
    await cubit.selectGame(endlessGame);
    held.complete();
    await first;
  }

  /// The player leaves the screen while the ranking is on its way.
  Future<void> whenThePlayerLeavesWhileItLoads() async {
    final cubit = _create();
    final held = _api.holdNext();
    final loading = cubit.load();
    await pumpEventQueue();
    await cubit.close();
    held.complete();
    try {
      await loading;
    } on Object catch (error) {
      _error = error;
    }
  }

  /// The screen shows the ranking of [gameId], or of its level [levelId].
  void thenTheScreenShowsTheRankingOf(String gameId, {String? levelId}) {
    expect(_state.gameId, gameId);
    expect(_state.levelId, levelId);
    final query = _shown.query;
    expect((query.game.gameId, query.levelId), (gameId, levelId));
  }

  /// The level selector offers [ids], in this order, after «All levels».
  void thenTheSelectorOffersTheLevels(List<String> ids) {
    expect([for (final level in _state.levels) level.id], ids);
  }

  /// The ranking shown is the last one downloaded, so the screen warns there
  /// is no connection (D-212).
  void thenTheRankingIsTheSavedOne() {
    expect(_shown.cached, isTrue);
  }

  /// The ranking shown comes from the API.
  void thenTheRankingIsFresh() {
    expect(_shown.cached, isFalse);
  }

  /// The screen says it could not reach the API and has nothing to show.
  void thenThereIsNoRankingBecauseThereIsNoConnection() {
    expect(
      _state.content,
      isA<LeaderboardNotShown>().having(
        (content) => content.failure,
        'failure',
        isA<NetworkFailure>(),
      ),
    );
  }

  /// Leaving threw nothing.
  void thenNothingFailed() {
    expect(_error, isNull, reason: 'loading threw $_error');
  }

  LeaderboardState get _state => _cubit!.state;

  LeaderboardPage get _shown => switch (_state.content) {
    LeaderboardShown(:final page) => page,
    final other => fail('no ranking is shown: $other'),
  };

  LeaderboardCubit _create() {
    final logger = FakeLogger();
    final cubit = LeaderboardCubit(
      topologyId: LevelMother.topology,
      initialGameId: endlessGame,
      gamesWithLevels: const {levelGame},
      getLeaderboard: LeaderboardCacheProxy(
        ExceptionAspect(
          GetLeaderboardUseCase(_api),
          logger,
          name: 'leaderboard-test',
        ),
        _cache,
      ),
      loadLevels: _Held(
        ExceptionAspect(
          LoadLevelsUseCase(
            FakeLevelRepository(bundled: _levels)..fails = _levelsCannotBeRead,
            FakeProgressRepository(),
            FakeProfileRepository(),
          ),
          logger,
          name: 'leaderboard-levels-test',
        ),
        () => _heldLevels?.future,
      ),
    );
    addTearDown(cubit.close);
    return _cubit = cubit;
  }
}

/// The levels, answered only once what [_wait] gives, if anything, completes.
final class _Held implements ICommandService<GameKey, List<LevelSummary>> {
  _Held(this._inner, this._wait);

  final ICommandService<GameKey, List<LevelSummary>> _inner;
  final Future<void>? Function() _wait;

  @override
  Future<Either<AppFailure, List<LevelSummary>>> execute(
    GameKey command,
  ) async {
    await _wait();
    return _inner.execute(command);
  }
}

/// An API that answers an empty ranking of whatever it is asked for.
final class _Rankings implements ILeaderboardGateway {
  bool offline = false;
  Completer<void>? _held;

  /// The next request waits until the returned completer completes.
  Completer<void> holdNext() => _held = Completer<void>();

  static LeaderboardPage pageOf(LeaderboardQuery query) => LeaderboardPage(
    query: query,
    kind: query.levelId == null
        ? LeaderboardKind.highScore
        : LeaderboardKind.levelByMoves,
    total: 0,
    entries: const [],
  );

  @override
  Future<LeaderboardPage> fetch(LeaderboardQuery query) async {
    final held = _held;
    _held = null;
    if (held != null) await held.future;
    if (offline) throw const NetworkException();
    return pageOf(query);
  }
}
