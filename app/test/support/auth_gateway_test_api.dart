import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hexa_application/hexa_application.dart';
import 'package:hexa_test_support/hexa_test_support.dart';
import 'package:hexablock_app/adapters/gateways/http_auth_gateway.dart';
import 'package:hexablock_app/frameworks/network/dio_api_client.dart';

import 'auth_response_mother.dart';
import 'fake_server.dart';

/// The accounts of the API through `HttpAuthGateway`, as a test sees it
/// (D-176, ESTRATEGIA-PRUEBAS §5.1).
///
/// `given…` sets what the API answers and returns this API so the calls
/// chain; `when…` asks for one account; `then…` checks what the request
/// carried and what came back or was thrown. The clock reads [now], so a
/// session of 24 h ends at [SessionMother.expiry]. The gateway talks to the
/// API through `DioApiClient` over a [FakeServer]: no test touches the
/// network.
final class AuthGatewayTestApi {
  /// When the account is created in the tests.
  static final DateTime now = SessionMother.expiry.subtract(
    const Duration(days: 1),
  );

  final _server = FakeServer();
  final _sessions = InMemorySessionStore();
  SignedIn? _answer;
  Object? _error;
  Object? _token;

  /// The API creates the account and answers 201 with [body] (an
  /// `AuthResponse` by default).
  AuthGatewayTestApi givenTheApiCreatesTheAccount([
    Map<String, Object?>? body,
  ]) {
    final answer = body ?? AuthResponseMother.of();
    _token = answer['accessToken'];
    _server.answersJson(201, answer);
    return this;
  }

  /// The API accepts the credentials and answers 200 with [body] (an
  /// `AuthResponse` by default).
  AuthGatewayTestApi givenTheApiSignsTheAccountIn([
    Map<String, Object?>? body,
  ]) {
    final answer = body ?? AuthResponseMother.of();
    _token = answer['accessToken'];
    _server.answersJson(200, answer);
    return this;
  }

  /// The device still keeps [session] of an account, as when it expired
  /// and the player signs in again (D-237).
  AuthGatewayTestApi givenTheDeviceKeeps(Session session) {
    _sessions.session = session;
    return this;
  }

  /// The API refuses with [status] and [problem] as its Problem Details,
  /// and [headers].
  AuthGatewayTestApi givenTheApiRefuses(
    int status,
    Map<String, Object?> problem, {
    Map<String, List<String>> headers = const {},
  }) {
    _server.answersJson(status, problem, headers: headers);
    return this;
  }

  /// The request went out, and no answer came before the time ran out.
  AuthGatewayTestApi givenTheAnswerNeverComes() {
    _server.fails(DioExceptionType.receiveTimeout);
    return this;
  }

  /// The player asks for [AccountMother.newAccount].
  Future<void> whenThePlayerRegisters() =>
      _when((gateway) => gateway.register(AccountMother.newAccount()));

  /// The player signs in with [AccountMother.credentials].
  Future<void> whenThePlayerSignsIn() =>
      _when((gateway) => gateway.login(AccountMother.credentials()));

  Future<void> _when(
    Future<SignedIn> Function(HttpAuthGateway gateway) ask,
  ) async {
    final client = DioApiClient(
      'https://api.hexablock.test',
      adapter: _server,
      sessions: GuardedSessionStore(_sessions),
    );
    addTearDown(client.close);
    try {
      _answer = await ask(HttpAuthGateway(client, FakeClock(startDate: now)));
    } on Object catch (error) {
      _error = error;
    }
  }

  /// The request was a `POST` to [path].
  void thenTheRequestWentTo(String path) {
    expect(_server.lastRequest?.method, 'POST');
    expect(_server.lastRequest?.uri.path, path);
  }

  /// The request carried no session token (SEC-MOB-01).
  void thenTheRequestCarriedNoToken() {
    expect(
      _server.lastRequest?.headers,
      isNot(contains(DioApiClient.authorization)),
    );
  }

  /// The request carried [body].
  void thenTheRequestCarried(Map<String, Object?> body) {
    expect(_server.lastRequest?.data, body);
  }

  /// The player is signed in as [signedIn].
  void thenThePlayerIsSignedInAs(SignedIn signedIn) {
    expect(_error, isNull, reason: 'the gateway threw $_error');
    expect(_answer, signedIn);
  }

  /// A [ConflictException] with [code] was thrown.
  void thenItIsAConflict(String code) {
    expect(
      _error,
      isA<ConflictException>().having((error) => error.code, 'code', code),
    );
  }

  /// A [ValidationException] with [fields] was thrown.
  void thenTheFieldsThatFailedAre(Map<String, String> fields) {
    expect(
      _error,
      isA<ValidationException>().having(
        (error) => error.fields,
        'fields',
        fields,
      ),
    );
  }

  /// A [NetworkException] with `timeout` was thrown: the request may have
  /// reached the API, so the aspect does not send it again (D-184).
  void thenItMayHaveReachedTheApi() {
    expect(
      _error,
      isA<NetworkException>().having(
        (error) => error.timeout,
        'timeout',
        isTrue,
      ),
    );
  }

  /// The API asked to wait [wait] before trying again: a
  /// [NetworkException] that says so, which the screen shows as too many
  /// attempts (D-182, D-183).
  void thenItAsksToWait(Duration wait) {
    expect(
      _error,
      isA<NetworkException>().having(
        (error) => error.retryAfter,
        'retryAfter',
        wait,
      ),
    );
  }

  /// The answer did not follow the contract: a [NetworkException] with
  /// `timeout`, because the account may exist (D-204, D-211), that does not
  /// show the token.
  void thenTheAnswerIsNotUnderstood() {
    expect(
      _error,
      isA<NetworkException>()
          .having((error) => error.timeout, 'timeout', isTrue)
          .having(
            (error) => error.toString(),
            'message',
            isNot(contains('$_token')),
          ),
    );
  }
}
