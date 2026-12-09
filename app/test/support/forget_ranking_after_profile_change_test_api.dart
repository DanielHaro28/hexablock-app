import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:hexa_application/hexa_application.dart';
import 'package:hexa_test_support/hexa_test_support.dart';
import 'package:hexablock_app/config/forget_ranking_after_profile_change.dart';
import 'package:hexablock_app/frameworks/persistence/memory_leaderboard_cache.dart';

/// A change of the active profile that forgets the ranking kept for offline
/// use, as a test sees it (D-176, ESTRATEGIA-PRUEBAS §5.1, H-04, D-246).
///
/// A test only says what happens: `given…` says what ranking the previous
/// account saw or still waits for and how the change of profile ends, and
/// returns this API so the calls chain; a single `when…` changes the
/// profile; and `then…` lets a ranking still on its way arrive, asks for
/// the ranking with no connection, through the real [LeaderboardCacheProxy]
/// over the real [MemoryLeaderboardCache], and checks what it shows. The
/// change of profile and the API are stubs that answer what the test says
/// (D-56).
final class ForgetRankingAfterProfileChangeTestApi {
  final _cache = MemoryLeaderboardCache();
  final _api = _StubLeaderboard();
  final _change = _StubProfileChange();
  Future<void>? _onItsWay;
  Either<AppFailure, Profile>? _result;

  late final _ranking = LeaderboardCacheProxy(_api, _cache);

  /// The previous account looked at the ranking, with its position [me],
  /// while it had a connection.
  Future<ForgetRankingAfterProfileChangeTestApi> givenTheAccountSawTheRanking(
    LeaderboardEntry me,
  ) async {
    _api.answer = Right(LeaderboardMother.page(me: me));
    await _ranking.execute(LeaderboardMother.query());
    return this;
  }

  /// The previous account asked for the ranking, with its position [me],
  /// and the API has not answered yet.
  ForgetRankingAfterProfileChangeTestApi givenTheAccountAskedForTheRanking(
    LeaderboardEntry me,
  ) {
    _api
      ..answer = Right(LeaderboardMother.page(me: me))
      ..holdTheAnswer();
    _onItsWay = _ranking.execute(LeaderboardMother.query());
    return this;
  }

  /// The change of profile fails with [failure].
  ForgetRankingAfterProfileChangeTestApi givenTheChangeFails(
    AppFailure failure,
  ) {
    _change.answer = Left(failure);
    return this;
  }

  /// The player signs up, signs in or signs out.
  Future<void> whenTheProfileChanges() async {
    if (_result != null) {
      throw StateError('a test has a single when… (Khorikov, p. 43-44)');
    }
    _result = await ForgetRankingAfterProfileChange(
      _change,
      _cache.clear,
    ).execute(());
  }

  /// With no connection, the ranking shows nothing kept: the failure of the
  /// network goes out as it came.
  Future<void> thenTheRankingShowsNoKeptPage() async => expect(
    await _offlineRanking(),
    const Left<AppFailure, LeaderboardPage>(NetworkFailure()),
  );

  /// The change of profile answered [result], as if nothing came after it.
  void thenTheChangeAnswered(Either<AppFailure, Profile> result) =>
      expect(_result, result);

  Future<Either<AppFailure, LeaderboardPage>> _offlineRanking() async {
    _api.releaseTheAnswer();
    await _onItsWay;
    _api.answer = const Left(NetworkFailure());
    return _ranking.execute(LeaderboardMother.query());
  }
}

/// A change of profile that answers [answer].
final class _StubProfileChange implements ICommandService<(), Profile> {
  Either<AppFailure, Profile> answer = Right(ProfileMother.guest());

  @override
  Future<Either<AppFailure, Profile>> execute(() command) async => answer;
}

/// A ranking API that answers [answer], at once or when it is released.
final class _StubLeaderboard
    implements ICommandService<LeaderboardQuery, LeaderboardPage> {
  late Either<AppFailure, LeaderboardPage> answer;
  Completer<void>? _held;
  Completer<void>? _waiting;

  /// The next request waits for [releaseTheAnswer] before it answers.
  void holdTheAnswer() => _held = Completer();

  /// The request that waits answers now.
  void releaseTheAnswer() {
    if (_waiting case final waiting? when !waiting.isCompleted) {
      waiting.complete();
    }
  }

  @override
  Future<Either<AppFailure, LeaderboardPage>> execute(
    LeaderboardQuery command,
  ) async {
    final reply = answer;
    final held = _waiting = _held;
    _held = null;
    await held?.future;
    return reply;
  }
}
