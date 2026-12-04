import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hexa_application/hexa_application.dart';
import 'package:hexa_test_support/hexa_test_support.dart';
import 'package:hexablock_app/adapters/gateways/api_errors.dart';
import 'package:hexablock_app/frameworks/network/api_client.dart';

/// A request to the API through the client of the app and `callApi`, as a
/// test sees it (D-176, ESTRATEGIA-PRUEBAS §5.1).
///
/// `given…` sets the session on the device and what the API answers, and
/// returns this API so the calls chain; `when…` sends one request; `then…`
/// checks what the request carried, what came back or what was thrown, and
/// the session left on the device. The API is a fake adapter of dio: no
/// test touches the network.
final class ApiTestApi {
  /// The base address of the API in the tests.
  static const baseUrl = 'https://api.hexablock.test';

  final _sessions = InMemorySessionStore();
  final _api = _FakeApi();
  Object? _answer;
  Object? _error;

  /// The player is logged in with [session].
  ApiTestApi givenTheSession(Session session) {
    _sessions.session = session;
    return this;
  }

  /// The API answers [status] with [problem] as its Problem Details, and a
  /// `Retry-After` of [retryAfter] if given.
  ApiTestApi givenTheApiAnswersTheProblem(
    int status,
    Map<String, Object?> problem, {
    String? retryAfter,
  }) {
    _api.answer = (_) => ResponseBody.fromString(
      jsonEncode(problem),
      status,
      headers: {
        Headers.contentTypeHeader: ['application/problem+json'],
        if (retryAfter != null) 'retry-after': [retryAfter],
      },
    );
    return this;
  }

  /// The API answers [status] with [problem] as plain text, without saying
  /// it is JSON.
  ApiTestApi givenTheApiAnswersTheProblemAsText(
    int status,
    Map<String, Object?> problem,
  ) {
    _api.answer = (_) => ResponseBody.fromString(jsonEncode(problem), status);
    return this;
  }

  /// The API answers 200 with [body].
  ApiTestApi givenTheApiAnswers(Map<String, Object?> body) {
    _api.answer = (_) => ResponseBody.fromString(
      jsonEncode(body),
      200,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
    return this;
  }

  /// The device has no network: the connection fails at once.
  ApiTestApi givenThereIsNoNetwork() => _failsWith(
    (request) => DioException.connectionError(
      requestOptions: request,
      reason: 'no network',
    ),
  );

  /// The connection to the API does not open in time.
  ApiTestApi givenTheConnectionTakesTooLong() => _failsWith(
    (request) => DioException.connectionTimeout(
      timeout: ApiTimeouts.connect,
      requestOptions: request,
    ),
  );

  /// The server closed the connection after the request went out, before
  /// its answer: dio says it is a connection error.
  ApiTestApi givenTheServerClosesTheConnectionBeforeAnswering() => _failsWith(
    (request) => DioException.connectionError(
      requestOptions: request,
      reason: _closedBeforeAnswering,
      error: HttpException(_closedBeforeAnswering, uri: request.uri),
    ),
  );

  /// The connection breaks while the answer is being read.
  ApiTestApi givenTheConnectionBreaksWhileAnswering() =>
      _failsWith((_) => const SocketException('Connection reset by peer'));

  /// The client of the app fails for a reason that is not the network.
  ApiTestApi givenTheClientFailsForAnotherReason() =>
      _failsWith((_) => StateError('a bug in the client'));

  /// The request was sent, but the answer does not come in time.
  ApiTestApi givenTheAnswerTakesTooLong() => _failsWith(
    (request) => DioException.receiveTimeout(
      timeout: ApiTimeouts.transfer,
      requestOptions: request,
    ),
  );

  /// The app sends one request to the API, `GET /v1/levels`.
  Future<void> whenTheAppCallsTheApi() async {
    final client = createApiClient(baseUrl: baseUrl, sessions: _sessions)
      ..httpClientAdapter = _api;
    addTearDown(client.close);
    try {
      final response = await callApi(() => client.get<Object?>('/v1/levels'));
      _answer = response.data;
    } on Object catch (error) {
      _error = error;
    }
  }

  /// The answer is [body], and nothing was thrown.
  void thenTheAnswerIs(Map<String, Object?> body) {
    expect(_error, isNull, reason: 'the call threw $_error');
    expect(_answer, body);
  }

  /// The request went to `GET /v1/levels` at [baseUrl] (SEC-MOB-02).
  void thenTheRequestWentToTheApi() {
    expect(_api.request?.uri, Uri.parse('$baseUrl/v1/levels'));
  }

  /// The request carried [token] as its bearer token (RFC 6750).
  void thenTheRequestCarriedTheToken(String token) {
    expect(
      _api.request?.headers[SessionInterceptor.authorization],
      'Bearer $token',
    );
  }

  /// The request carried no token.
  void thenTheRequestCarriedNoToken() {
    expect(
      _api.request?.headers,
      isNot(contains(SessionInterceptor.authorization)),
    );
  }

  /// A [NetworkException] was thrown: no network, or the time ran out,
  /// as [timeout] says (D-184).
  void thenItIsANetworkError({required bool timeout}) {
    expect(
      _error,
      isA<NetworkException>()
          .having((error) => error.timeout, 'timeout', timeout)
          .having((error) => error.retryAfter, 'retryAfter', isNull),
    );
  }

  /// A [NetworkException] of a 429 was thrown, asking to wait [wait]
  /// (D-182, D-183).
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

  /// A [SessionExpiredException] was thrown.
  void thenTheSessionExpired() {
    expect(_error, isA<SessionExpiredException>());
  }

  /// A [ConflictException] with [code] was thrown.
  void thenItIsAConflict(String code) {
    expect(
      _error,
      isA<ConflictException>().having((error) => error.code, 'code', code),
    );
  }

  /// A [ValidationException] with [fields] was thrown: the code of each
  /// field that failed, by its JSON pointer.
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

  /// The error of dio went on as it was: ARQ-03 §2 does not name it, so it
  /// ends as an `UnexpectedFailure` (D-211).
  void thenTheErrorIsNotTranslated() {
    expect(_error, isA<DioException>());
  }

  /// The device no longer has a session (SEC-MOB-04).
  void thenTheSessionIsCleared() {
    expect(_sessions.session, isNull);
  }

  /// The device still has [session].
  void thenTheSessionIsStill(Session session) {
    expect(_sessions.session, session);
  }

  static const _closedBeforeAnswering =
      'Connection closed before full header was received';

  ApiTestApi _failsWith(Object Function(RequestOptions) failure) {
    _api.failure = failure;
    return this;
  }
}

/// The API, as an adapter of dio that answers what the test says and keeps
/// the last request (D-56).
final class _FakeApi implements HttpClientAdapter {
  ResponseBody Function(RequestOptions request)? answer;
  Object Function(RequestOptions request)? failure;
  RequestOptions? request;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    request = options;
    if (failure case final failure?) throw failure(options);
    final answer = this.answer ?? fail('Say what the API answers');
    return answer(options);
  }

  @override
  void close({bool force = false}) {}
}
