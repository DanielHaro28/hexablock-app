import 'package:flutter_test/flutter_test.dart';
import 'package:hexa_application/hexa_application.dart';
import 'package:hexa_test_support/hexa_test_support.dart';
import 'package:hexablock_app/adapters/gateways/http_progress_gateway.dart';
import 'package:hexablock_app/frameworks/network/dio_api_client.dart';

import 'fake_server.dart';
import 'problem_json_mother.dart';

/// The progress of the account through `HttpProgressGateway`, as a test
/// sees it (D-176, ESTRATEGIA-PRUEBAS §5.1): the request that goes out and
/// the [GameProgress] it reads from the answer (RN-COM-86, 90, D-204,
/// SEC-MOB-06).
///
/// A test only says what happens: `given…` sets the session and how the
/// server answers and returns this API so the calls chain; a single
/// `when…` sends an update or reads all the progress; and `then…` checks
/// the request, what was read or the exception thrown. This class builds
/// the gateway over the real `DioApiClient` and a [FakeServer], so no test
/// opens a connection.
///
/// The `AppException` of the `when…` is kept for the `then…` that expects
/// it; if none did, the test fails when it ends.
final class ProgressGatewayTestApi {
  static const _baseUrl = 'https://hexablock-api.example';

  final _server = FakeServer();
  final _sessions = InMemorySessionStore();

  bool _acted = false;
  GameProgress? _answer;
  List<GameProgress>? _all;
  Object? _error;
  bool _errorExpected = false;

  /// The player is signed in with [session].
  ProgressGatewayTestApi givenTheSession(Session session) {
    _before();
    _sessions.session = session;
    return this;
  }

  /// The server answers 200 with [json], which may not follow the
  /// contract.
  ProgressGatewayTestApi givenTheServerAnswers(Object? json) {
    _before();
    _server.answersJson(200, json);
    return this;
  }

  /// The server rejects the token with a 401 (RN-COM-87).
  ProgressGatewayTestApi givenTheServerRejectsTheSession() {
    _before();
    _server.answersJson(401, ProblemJsonMother.unauthorized());
    return this;
  }

  /// The gateway sends [update].
  Future<void> whenTheProgressIsSent(GameProgress update) =>
      _when((gateway) async => _answer = await gateway.push(update));

  Future<void> _when(
    Future<void> Function(HttpProgressGateway gateway) action,
  ) async {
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
      await action(HttpProgressGateway(client));
    } on AppException catch (error) {
      _error = error;
    }
  }

  /// The gateway reads all the progress of the account (RN-COM-90).
  Future<void> whenAllTheProgressIsRead() =>
      _when((gateway) async => _all = await gateway.pullAll());

  /// The only request was a `GET` of [path] of the API.
  void thenTheGetWentTo(String path) {
    expect(_server.requests, [Uri.parse('$_baseUrl$path')]);
    expect(_server.lastRequest?.method, 'GET');
  }

  /// All the progress read is [games], in this order.
  void thenAllTheProgressIs(List<GameProgress> games) {
    expect(_error, isNull, reason: 'the when… failed: $_error');
    expect(_all, games);
  }

  /// The only request was a `PUT` to [path] of the API, with [body] as
  /// JSON.
  void thenThePutWentTo(String path, Map<String, Object?> body) {
    expect(_server.requests, [Uri.parse('$_baseUrl$path')]);
    final request = _server.lastRequest;
    expect(request?.method, 'PUT');
    expect(request?.data, body);
  }

  /// The request carried the token of [session].
  void thenTheRequestCarriedTheTokenOf(Session session) {
    expect(
      _server.lastRequest?.headers[DioApiClient.authorization],
      'Bearer ${session.accessToken}',
    );
  }

  /// What the server consolidated reads as [answer].
  void thenTheAnswerIs(GameProgress answer) {
    expect(_error, isNull, reason: 'the when… failed: $_error');
    expect(_answer, answer);
  }

  /// The answer does not follow the contract or does not answer what was
  /// sent: a [NetworkException] with `timeout` (D-204, D-211).
  void thenTheAnswerIsNotUnderstood() {
    _errorExpected = true;
    expect(
      _error,
      isA<NetworkException>().having((error) => error.timeout, 'timeout', true),
    );
  }

  /// The session expired: a [SessionExpiredException], and the device
  /// forgot the token (RN-COM-87, SEC-MOB-04).
  void thenTheSessionExpired() {
    _errorExpected = true;
    expect(_error, isA<SessionExpiredException>());
    expect(_sessions.session, isNull);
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
