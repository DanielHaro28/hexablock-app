import 'package:flutter_test/flutter_test.dart';
import 'package:hexa_application/hexa_application.dart';
import 'package:hexa_test_support/hexa_test_support.dart';
import 'package:hexablock_app/adapters/gateways/http_leaderboard_gateway.dart';
import 'package:hexablock_app/frameworks/network/dio_api_client.dart';

import 'fake_server.dart';

/// The rankings of the API, as a test sees them through
/// `HttpLeaderboardGateway` (D-176, ESTRATEGIA-PRUEBAS §5.1): the request
/// it sends and the [LeaderboardPage] it reads from the answer (RN-COM-100
/// to 107, D-204, SEC-MOB-06).
///
/// A test only says what happens: `given…` sets how the server answers and
/// returns this API so the calls chain; a single `when…` asks for a
/// ranking; `then…` checks the page, the request or the exception. This
/// class builds the gateway over the real `DioApiClient` and a
/// [FakeServer], so no test opens a connection. A test fails if the
/// gateway threw and no `then…` expected it.
final class LeaderboardGatewayTestApi {
  static const _baseUrl = 'https://hexablock-api.example';

  final _server = FakeServer();
  final _sessions = InMemorySessionStore();

  LeaderboardQuery? _query;
  LeaderboardPage? _page;
  Object? _error;
  bool _errorExpected = false;

  /// The device keeps [session], as when the player is signed in.
  LeaderboardGatewayTestApi givenThePlayerIsSignedIn(Session session) {
    _sessions.session = session;
    return this;
  }

  /// The server answers 200 with [page], which may not be a page of the
  /// contract.
  LeaderboardGatewayTestApi givenTheServerAnswers(Object? page) {
    _server.answersJson(200, page);
    return this;
  }

  /// The gateway asks for the ranking of [gameId] on [topologyId], or of
  /// its level [levelId], from [offset].
  Future<void> whenTheRankingIsFetched(
    String gameId,
    String topologyId, {
    String? levelId,
    int offset = 0,
  }) async {
    final client = DioApiClient(
      _baseUrl,
      adapter: _server,
      sessions: GuardedSessionStore(_sessions),
    );
    addTearDown(client.close);
    addTearDown(_noErrorWasMissed);
    final query = LeaderboardQuery(
      GameKey(gameId, topologyId),
      levelId: levelId,
      offset: offset,
    );
    _query = query;
    try {
      _page = await HttpLeaderboardGateway(client).fetch(query);
    } on AppException catch (error) {
      _error = error;
    }
  }

  /// The request carried the token of [session], so the answer can bring
  /// the position of the player (RN-COM-106).
  void thenTheRequestCarriedTheTokenOf(Session session) {
    expect(
      _server.lastRequest?.headers[DioApiClient.authorization],
      'Bearer ${session.accessToken}',
    );
  }

  /// The only request went to [pathAndQuery] of the API.
  void thenTheRequestWentTo(String pathAndQuery) {
    expect(_server.requests, [Uri.parse('$_baseUrl$pathAndQuery')]);
  }

  /// The page is the one asked for, ordered as [kind] says, with [total]
  /// players, the [entries], in this order, and the player's position [me].
  void thenThePageIs(
    LeaderboardKind kind, {
    required int total,
    required List<LeaderboardEntry> entries,
    LeaderboardEntry? me,
  }) {
    expect(_error, isNull, reason: 'the gateway threw $_error');
    expect(
      _page,
      LeaderboardPage(
        query: _query!,
        kind: kind,
        total: total,
        entries: entries,
        me: me,
      ),
    );
  }

  /// The page lists the players in this order, each with the position the
  /// server gave it, as [ranks] says (E-COM-3).
  void thenTheRanksAre(List<(int rank, String displayName)> ranks) {
    expect(_error, isNull, reason: 'the gateway threw $_error');
    expect([
      for (final entry in _page!.entries) (entry.rank, entry.displayName),
    ], ranks);
  }

  /// The page says the player's own position is [me] (RN-COM-106).
  void thenThePositionOfThePlayerIs(LeaderboardEntry me) {
    expect(_error, isNull, reason: 'the gateway threw $_error');
    expect(_page?.me, me);
  }

  /// The answer did not follow the contract: a [NetworkException] with
  /// `timeout`, the error of an answer the app cannot use (D-204, D-211).
  void thenTheAnswerIsNotUnderstood() {
    _errorExpected = true;
    expect(
      _error,
      isA<NetworkException>().having(
        (error) => error.timeout,
        'timeout',
        isTrue,
      ),
    );
  }

  /// A test whose `then…` only looks at the request still fails if the
  /// gateway threw, so a fixture that is not the page asked for is never
  /// hidden.
  void _noErrorWasMissed() {
    if (_error != null && !_errorExpected) {
      fail('the gateway threw $_error, and no then… expected it');
    }
  }
}
