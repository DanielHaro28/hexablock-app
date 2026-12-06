import 'package:hexa_application/hexa_application.dart';
import 'package:test/test.dart';

import '../application/fake_leaderboard_gateway.dart';
import '../mothers/leaderboard_mother.dart';

/// Reading a ranking, as a test sees it (D-176, ESTRATEGIA-PRUEBAS §5.1).
///
/// A test only says what happens: `given…` sets what the API answers and
/// returns this API so the calls chain; `when…` asks for a ranking;
/// `then…` checks what the player sees and what reached the API. This
/// class builds the use case over a gateway in memory (D-56).
final class LeaderboardTestApi {
  final _rankings = FakeLeaderboardGateway();

  Either<AppFailure, LeaderboardPage>? _result;
  Object? _error;

  /// The API answers [page].
  LeaderboardTestApi givenTheApiAnswers(LeaderboardPage page) {
    _rankings.answer = page;
    return this;
  }

  /// The API cannot be reached: the gateway throws [failure].
  LeaderboardTestApi givenTheApiFails(AppException failure) {
    _rankings.failure = failure;
    return this;
  }

  /// The player opens the ranking of [query] ([LeaderboardMother.query]
  /// by default).
  Future<void> whenThePlayerOpensTheRanking([LeaderboardQuery? query]) async {
    final getLeaderboard = GetLeaderboardUseCase(_rankings);
    try {
      _result = await getLeaderboard.execute(
        query ?? LeaderboardMother.query(),
      );
    } on Object catch (error) {
      _error = error;
    }
  }

  /// The player sees [page].
  void thenThePlayerSees(LeaderboardPage page) {
    expect(_error, isNull, reason: 'the use case threw $_error');
    expect(_result, Right<AppFailure, LeaderboardPage>(page));
  }

  /// The API was asked for [query], and nothing else.
  void thenTheApiWasAskedFor(LeaderboardQuery query) {
    expect(_rankings.asked, [query]);
  }

  /// What the gateway threw came out of the use case, for the exception
  /// aspect to turn into a failure (D-161).
  void thenTheFailureComesThrough(AppException failure) {
    expect(_error, same(failure));
  }
}
