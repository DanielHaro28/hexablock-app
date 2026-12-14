import 'package:flutter_test/flutter_test.dart';
import 'package:hexa_application/hexa_application.dart';
import 'package:hexa_test_support/hexa_test_support.dart';
import 'package:hexablock_app/adapters/gateways/http_level_gateway.dart';
import 'package:hexablock_app/frameworks/network/dio_api_client.dart';

import 'fake_server.dart';
import 'level_mapper_mother.dart';
import 'problem_json_mother.dart';

/// The levels the server publishes, as a test sees them through
/// `HttpLevelGateway` (D-176, ESTRATEGIA-PRUEBAS §5.1): the page it asks
/// for and the [LevelPage] it builds from the answer (RN-COM-77, D-200,
/// D-204, SEC-MOB-06).
///
/// A test only says what happens: `given…` sets how the server answers and
/// returns this API so the calls chain; a single `when…` asks for a page;
/// and `then…` checks the page, the request that went out or the exception
/// thrown. This class builds the gateway over the real `DioApiClient` and a
/// [FakeServer], so no test opens a connection.
///
/// The `AppException` of the `when…` is kept for the `then…` that expects
/// it; if none did, the test fails when it ends.
final class LevelGatewayTestApi {
  static const _baseUrl = 'https://hexablock-api.example';

  final _server = FakeServer();
  final _sessions = InMemorySessionStore();

  bool _acted = false;
  LevelPage? _page;
  Object? _error;
  bool _errorExpected = false;

  /// The server publishes [levels], written as the contract writes them,
  /// with [nextCursor].
  LevelGatewayTestApi givenTheServerPublishes(
    List<Object?> levels, {
    String nextCursor = 'c1',
  }) => givenTheServerAnswers({'levels': levels, 'nextCursor': nextCursor});

  /// The device keeps [session], as when the player is signed in.
  LevelGatewayTestApi givenThePlayerIsSignedIn(Session session) {
    _sessions.session = session;
    return this;
  }

  /// The server answers 200 with [page], which may not be a page of the
  /// contract.
  LevelGatewayTestApi givenTheServerAnswers(Object? page) {
    _before();
    _server.answersJson(200, page);
    return this;
  }

  /// The server cannot read the cursor of the first request and answers
  /// it with a 400 on `/cursor`, as `hexablock-api` does (D-204).
  LevelGatewayTestApi givenTheServerRefusesTheCursor() {
    _before();
    _server.firstAnswersJson(400, ProblemJsonMother.invalidCursor());
    return this;
  }

  /// The server refuses every request with a 400 on `/cursor`, even one
  /// that sends no cursor.
  LevelGatewayTestApi givenTheServerAlwaysRefusesTheCursor() {
    _before();
    _server.answersJson(400, ProblemJsonMother.invalidCursor());
    return this;
  }

  /// The server refuses the first request with a 400 on the field
  /// [pointer].
  LevelGatewayTestApi givenTheServerRefusesTheField(String pointer) {
    _before();
    _server.firstAnswersJson(400, ProblemJsonMother.invalidField(pointer));
    return this;
  }

  /// The server answers [status] without a body.
  LevelGatewayTestApi givenTheServerFails(int status) {
    _before();
    _server.answersJson(status, null);
    return this;
  }

  /// The gateway asks for the levels of [gameId] on [topologyId] published
  /// after [since].
  Future<void> whenAPageIsFetched(
    String gameId,
    String topologyId, {
    String? since,
  }) async {
    _before();
    _acted = true;
    addTearDown(_end);
    final client = DioApiClient(
      _baseUrl,
      adapter: _server,
      sessions: GuardedSessionStore(_sessions),
    );
    addTearDown(client.close);
    try {
      _page = await HttpLevelGateway(
        client,
        LevelMapperMother.ofTheApp(),
      ).fetchPublished(GameKey(gameId, topologyId), since: since);
    } on AppException catch (error) {
      _error = error;
    }
  }

  /// The page has the levels [ids], in this order, and [rejected] levels
  /// that did not follow the contract (D-200).
  void thenThePageHas(List<String> ids, {int rejected = 0}) {
    final page = _thePage;
    expect([for (final level in page.levels) level.id], ids);
    expect(page.rejected, rejected);
  }

  /// The cursor to send next time is [cursor] (RN-COM-77).
  void thenTheNextCursorIs(String cursor) {
    expect(_thePage.nextCursor, cursor);
  }

  /// The request carried no session token: the levels are public
  /// (SEC-MOB-01).
  void thenTheRequestCarriedNoToken() {
    expect(
      _server.lastRequest?.headers,
      isNot(contains(DioApiClient.authorization)),
    );
  }

  /// The only request went to [pathAndQuery] of the API.
  void thenTheRequestWentTo(String pathAndQuery) {
    expect(_server.requests, [Uri.parse('$_baseUrl$pathAndQuery')]);
  }

  /// The requests went to [pathsAndQueries] of the API, in this order.
  void thenTheRequestsWentTo(List<String> pathsAndQueries) {
    expect(_server.requests, [
      for (final pathAndQuery in pathsAndQueries)
        Uri.parse('$_baseUrl$pathAndQuery'),
    ]);
  }

  /// The `when…` failed with a [ValidationException] on [pointer].
  void thenItFailsWithAnInvalidField(String pointer) {
    _errorExpected = true;
    expect(
      _error,
      isA<ValidationException>().having(
        (error) => error.fields.keys,
        'fields',
        [pointer],
      ),
    );
  }

  /// The `when…` failed with a [NetworkException], the error of an answer
  /// the app cannot use (D-204); it came from the server, so it is a
  /// `timeout` (D-211).
  void thenItFailsWithANetworkException() {
    _errorExpected = true;
    expect(
      _error,
      isA<NetworkException>().having((error) => error.timeout, 'timeout', true),
    );
  }

  LevelPage get _thePage {
    expect(_error, isNull, reason: 'the when… failed: $_error');
    return _page ?? fail('No when… fetched a page');
  }

  void _end() {
    if (_error != null && !_errorExpected) {
      fail('The when… failed and no then… expected it: $_error');
    }
  }

  void _before() {
    if (_acted) {
      throw StateError('a test has a single when… (Khorikov, p. 43-44)');
    }
  }
}
