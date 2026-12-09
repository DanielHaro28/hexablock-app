import 'package:hexa_application/hexa_application.dart';
import 'package:test/test.dart';

import '../application/fake_leaderboard_cache.dart';
import '../application/fake_leaderboard_gateway.dart';
import '../application/fake_logger.dart';
import '../mothers/leaderboard_mother.dart';

/// Reading a ranking with and without a connection, as a test sees it
/// (D-176, D-212, ESTRATEGIA-PRUEBAS §5.1).
///
/// A test only says what happens: `given…` sets what the API answers and
/// what was downloaded before, and returns this API so the calls chain;
/// `when…` opens a ranking; `then…` checks what the player sees and what
/// was kept. This class builds `GetLeaderboard` as the app does around its
/// gateway: the exception aspect turns what the gateway throws into a
/// failure, and the cache proxy wraps it, over a gateway and a cache in
/// memory (D-56).
final class LeaderboardCacheTestApi {
  final _rankings = FakeLeaderboardGateway();
  final _cache = FakeLeaderboardCache();

  Either<AppFailure, LeaderboardPage>? _result;

  late final ICommandService<LeaderboardQuery, LeaderboardPage>
  _getLeaderboard = LeaderboardCacheProxy(
    ExceptionAspect(
      GetLeaderboardUseCase(_rankings),
      FakeLogger(),
      name: 'GetLeaderboard',
    ),
    _cache,
  );

  /// The API answers [page].
  LeaderboardCacheTestApi givenTheApiAnswers(LeaderboardPage page) {
    _rankings.answer = page;
    return this;
  }

  /// The API cannot be reached: the gateway throws [failure].
  LeaderboardCacheTestApi givenTheApiFails(AppException failure) {
    _rankings.failure = failure;
    return this;
  }

  /// The app already downloaded [page] for [query]
  /// ([LeaderboardMother.query] by default).
  LeaderboardCacheTestApi givenTheAppKept(
    LeaderboardPage page, [
    LeaderboardQuery? query,
  ]) {
    _cache.keep(query ?? LeaderboardMother.query(), page);
    return this;
  }

  /// The active profile changes while the API answers, so the app forgets
  /// the pages it kept (H-04, D-246).
  LeaderboardCacheTestApi givenTheProfileChangesWhileTheApiAnswers() {
    _rankings.whileFetching = _cache.forget;
    return this;
  }

  /// The app keeps no page.
  void thenTheAppKeepsNothing() {
    expect(_cache.pages, isEmpty);
  }

  /// The player opens the ranking of [query] ([LeaderboardMother.query]
  /// by default).
  Future<void> whenThePlayerOpensTheRanking([LeaderboardQuery? query]) async {
    _result = await _getLeaderboard.execute(query ?? LeaderboardMother.query());
  }

  /// The player sees [page].
  void thenThePlayerSees(LeaderboardPage page) {
    expect(_result, Right<AppFailure, LeaderboardPage>(page));
  }

  /// The player sees [failure] and no ranking.
  void thenThePlayerIsTold(AppFailure failure) {
    expect(_result, Left<AppFailure, LeaderboardPage>(failure));
  }

  /// The app keeps [page] as the last one of [query]
  /// ([LeaderboardMother.query] by default), and nothing else.
  void thenTheAppKeeps(LeaderboardPage page, [LeaderboardQuery? query]) {
    expect(_cache.pages, {query ?? LeaderboardMother.query(): page});
  }
}
