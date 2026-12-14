import 'package:dio/dio.dart' show DioExceptionType;
import 'package:flutter_test/flutter_test.dart';
import 'package:hexa_application/hexa_application.dart';
import 'package:hexa_test_support/hexa_test_support.dart';
import 'package:hexablock_app/adapters/gateways/http_wallet_gateway.dart';
import 'package:hexablock_app/frameworks/network/dio_api_client.dart';

import 'fake_server.dart';
import 'problem_json_mother.dart';

/// The honey of the account through `HttpWalletGateway`, as a test sees it
/// (D-176, ESTRATEGIA-PRUEBAS §5.1): the request that goes out and the
/// [SpendsResult] or [RemoteWallet] it reads from the answer (RN-ECO-30 to
/// 34, D-204, SEC-MOB-06).
///
/// A test only says what happens: `given…` sets the session and how the
/// server answers and returns this API so the calls chain; a single
/// `when…` sends spend entries or reads the wallet; and `then…` checks the
/// request, what was read or the exception thrown. This class builds the
/// gateway over the real `DioApiClient` and a [FakeServer], so no test
/// opens a connection, and every error is the one the progress gets.
///
/// The `AppException` of the `when…` is kept for the `then…` that expects
/// it; if none did, the test fails when it ends.
final class WalletGatewayTestApi {
  static const _baseUrl = 'https://hexablock-api.example';

  final _server = FakeServer();
  final _sessions = InMemorySessionStore();

  bool _acted = false;
  SpendsResult? _result;
  RemoteWallet? _wallet;
  Object? _error;
  bool _errorExpected = false;

  /// The player is signed in with [session].
  WalletGatewayTestApi givenTheSession(Session session) {
    _before();
    _sessions.session = session;
    return this;
  }

  /// The server answers 200 with [json], which may not follow the
  /// contract.
  WalletGatewayTestApi givenTheServerAnswers(Object? json) {
    _before();
    _server.answersJson(200, json);
    return this;
  }

  /// The server rejects the token with a 401 (RN-COM-87).
  WalletGatewayTestApi givenTheServerRejectsTheSession() =>
      givenTheServerRefuses(401, ProblemJsonMother.unauthorized());

  /// The server refuses with [status] and [problem] as its Problem
  /// Details, and [headers].
  WalletGatewayTestApi givenTheServerRefuses(
    int status,
    Map<String, Object?> problem, {
    Map<String, List<String>> headers = const {},
  }) {
    _before();
    _server.answersJson(status, problem, headers: headers);
    return this;
  }

  /// The device cannot open a connection to the server.
  WalletGatewayTestApi givenThereIsNoConnection() {
    _before();
    _server.fails(DioExceptionType.connectionTimeout);
    return this;
  }

  /// The gateway sends [entries].
  Future<void> whenTheSpendsAreSent(List<SpendEntry> entries) =>
      _when((gateway) async => _result = await gateway.pushSpends(entries));

  /// The gateway reads the wallet of the account (RN-ECO-34).
  Future<void> whenTheWalletIsRead() =>
      _when((gateway) async => _wallet = await gateway.fetch());

  Future<void> _when(
    Future<void> Function(HttpWalletGateway gateway) action,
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
      await action(HttpWalletGateway(client));
    } on AppException catch (error) {
      _error = error;
    }
  }

  /// The only request was a `POST` to [path] of the API, with [body] as
  /// JSON.
  void thenThePostWentTo(String path, Map<String, Object?> body) {
    expect(_server.requests, [Uri.parse('$_baseUrl$path')]);
    final request = _server.lastRequest;
    expect(request?.method, 'POST');
    expect(request?.data, body);
  }

  /// The only request was a `GET` of [path] of the API.
  void thenTheGetWentTo(String path) {
    expect(_server.requests, [Uri.parse('$_baseUrl$path')]);
    expect(_server.lastRequest?.method, 'GET');
  }

  /// The request carried the token of [session].
  void thenTheRequestCarriedTheTokenOf(Session session) {
    expect(
      _server.lastRequest?.headers[DioApiClient.authorization],
      'Bearer ${session.accessToken}',
    );
  }

  /// What the server did with the entries reads as [result].
  void thenTheResultIs(SpendsResult result) {
    expect(_error, isNull, reason: 'the when… failed: $_error');
    expect(_result, result);
  }

  /// The wallet of the account reads as [wallet].
  void thenTheWalletIs(RemoteWallet wallet) {
    expect(_error, isNull, reason: 'the when… failed: $_error');
    expect(_wallet, wallet);
  }

  /// The answer does not follow the contract or does not answer what was
  /// sent: a [NetworkException] with `timeout`, so the entries stay pending
  /// (D-204, D-211, RN-ECO-30).
  void thenTheAnswerIsNotUnderstood() => thenItMayHaveReachedTheServer();

  /// The request may have reached the server: a [NetworkException] with
  /// `timeout` (a 413, a 5xx, D-211).
  void thenItMayHaveReachedTheServer() {
    _errorExpected = true;
    expect(
      _error,
      isA<NetworkException>().having((error) => error.timeout, 'timeout', true),
    );
  }

  /// The request never left the device: a [NetworkException] without
  /// `timeout`.
  void thenItNeverLeftTheDevice() {
    _errorExpected = true;
    expect(
      _error,
      isA<NetworkException>().having(
        (error) => error.timeout,
        'timeout',
        false,
      ),
    );
  }

  /// The server asked to wait [wait] before trying again (D-183).
  void thenItAsksToWait(Duration wait) {
    _errorExpected = true;
    expect(
      _error,
      isA<NetworkException>().having(
        (error) => error.retryAfter,
        'retryAfter',
        wait,
      ),
    );
  }

  /// The server refused the body: a [ValidationException] with [fields].
  void thenTheFieldsThatFailedAre(Map<String, String> fields) {
    _errorExpected = true;
    expect(
      _error,
      isA<ValidationException>().having(
        (error) => error.fields,
        'fields',
        fields,
      ),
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
