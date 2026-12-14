import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hexa_application/hexa_application.dart';
import 'package:hexa_test_support/hexa_test_support.dart';
import 'package:hexablock_app/frameworks/network/dio_api_client.dart';

import 'fake_server.dart';

/// The HexaBlock API as a test sees it through `DioApiClient` (D-176,
/// ESTRATEGIA-PRUEBAS §5.1): what a gateway gets for each answer of the
/// server (ADR-001, ARQ-03 §2, D-203, D-204).
///
/// A test only says what happens: `given…` sets where the API is, the
/// account session on the device and how the server answers, and returns
/// this API so the calls chain; a single `when…` asks for a path or posts
/// to it; and `then…` checks the JSON that came, the exception thrown, the
/// request that went out or the session left on the device. This class builds the
/// client over a [FakeServer], so no test opens a connection, with the
/// time limit of the app, or a millisecond where a test says it runs out,
/// so no test waits.
///
/// The `AppException` or `ArgumentError` of the `when…` is kept for the
/// `then…` that expects it; if none did, the test fails when it ends.
final class ApiClientTestApi {
  final _server = FakeServer();
  final _sessions = InMemorySessionStore();

  /// The store the client and the other account share, as in the app.
  late final _guarded = GuardedSessionStore(_sessions);
  var _deadline = DioApiClient.maxDuration;

  /// The time limit of a test where it runs out: a test never waits for it.
  static const _tick = Duration(milliseconds: 1);
  var _baseUrl = 'https://hexablock-api.example';
  var _sent = 0;

  bool _acted = false;
  Object? _json;
  Object? _error;
  bool _errorExpected = false;

  /// The build gives [baseUrl] as the URL of the API.
  ApiClientTestApi givenTheApiAt(String baseUrl) =>
      _given(() => _baseUrl = baseUrl);

  /// The server answers [status] with [json] and [headers].
  ApiClientTestApi givenTheServerAnswers(
    int status,
    Object? json, {
    Map<String, List<String>> headers = const {},
  }) => _given(() => _server.answersJson(status, json, headers: headers));

  /// The server answers [status] with [text], which may not be JSON.
  ApiClientTestApi givenTheServerAnswersText(int status, String text) =>
      _given(() => _server.answersText(status, text));

  /// The server answers [mebibytes] MiB, declaring their length in
  /// `content-length` only if [declared].
  ApiClientTestApi givenTheServerSends(
    int mebibytes, {
    bool declared = false,
  }) => _given(() {
    _sent = mebibytes;
    _server.answersMiB(mebibytes, declared: declared);
  });

  /// The server holds its answer, [status] with [json], until the `when…`
  /// lets it go.
  ApiClientTestApi givenTheServerAnswersLate(int status, Object? json) =>
      _given(() => _server.answersJsonLate(status, json));

  /// The player is signed in with [session] (SEC-MOB-01).
  ApiClientTestApi givenTheSession(Session session) =>
      _given(() => _sessions.session = session);

  /// The server closes the connection after the request went out, before
  /// answering: dio says it is a connection error.
  ApiClientTestApi givenTheServerClosesTheConnectionBeforeAnswering() => _given(
    () => _server.failsWith(
      DioException.connectionError(
        requestOptions: RequestOptions(),
        reason: _closedBeforeAnswering,
        error: const HttpException(_closedBeforeAnswering),
      ),
    ),
  );

  /// The connection breaks while the request is sent or answered.
  ApiClientTestApi givenTheConnectionBreaks() => _given(
    () => _server.failsWith(const SocketException('Connection reset by peer')),
  );

  /// The device has no connection.
  ApiClientTestApi givenThereIsNoConnection() =>
      _given(() => _server.fails(DioExceptionType.connectionError));

  /// The certificate of the server is not valid.
  ApiClientTestApi givenTheCertificateIsBad() =>
      _given(() => _server.fails(DioExceptionType.badCertificate));

  /// The request runs out of time while it [phase].
  ApiClientTestApi givenTheRequestTimesOutWhile(RequestPhase phase) => _given(
    () => _server.fails(switch (phase) {
      RequestPhase.connecting => DioExceptionType.connectionTimeout,
      RequestPhase.sending => DioExceptionType.sendTimeout,
      RequestPhase.waitingForTheAnswer => DioExceptionType.receiveTimeout,
    }),
  );

  /// The server never answers, and the time limit of the request runs out.
  ApiClientTestApi givenTheServerNeverAnswers() => _given(() {
    _server.neverAnswers();
    _deadline = _tick;
  });

  /// The server starts the answer and never sends its body, and the time
  /// limit of the request runs out.
  ApiClientTestApi givenTheBodyStalls() => _given(() {
    _server.stallsTheBody();
    _deadline = _tick;
  });

  /// The client asks for [path] with [query], [authenticated] or not.
  Future<void> whenGetting(
    String path, {
    Map<String, String> query = const {},
    bool authenticated = false,
  }) => _when(
    (client) =>
        client.getJson(path, query: query, authenticated: authenticated),
  );

  /// The client posts [body] to [path], [authenticated] or not.
  Future<void> whenPosting(
    String path,
    Map<String, Object?> body, {
    bool authenticated = false,
  }) => _when(
    (client) => client.postJson(path, body, authenticated: authenticated),
  );

  /// The client puts [body] at [path], [authenticated] or not.
  Future<void> whenPutting(
    String path,
    Map<String, Object?> body, {
    bool authenticated = false,
  }) => _when(
    (client) => client.putJson(path, body, authenticated: authenticated),
  );

  /// A request with the session kept is on its way to [path] when another
  /// account signs in on the device with [other]; then the answer the
  /// server held comes ([givenTheServerAnswersLate], #371).
  Future<void> whenAnotherAccountSignsInWhileARequestWaits(
    String path,
    Session other,
  ) => _when((client) async {
    final request = client.getJson(path, authenticated: true);
    // The request read the session it sends before this point.
    await pumpEventQueue();
    await _guarded.clear();
    await _guarded.write(other);
    _server.release();
    return request;
  });

  Future<void> _when(Future<Object?> Function(DioApiClient) request) async {
    _before();
    _acted = true;
    addTearDown(_end);
    try {
      final client = DioApiClient(
        _baseUrl,
        adapter: _server,
        sessions: _guarded,
        deadline: _deadline,
      );
      addTearDown(client.close);
      _json = await request(client);
    } on AppException catch (error) {
      _error = error;
    } on ArgumentError catch (error) {
      _error = error;
    }
  }

  /// The JSON that came is [json].
  void thenTheJsonIs(Object? json) {
    _expectNoError();
    expect(_json, json);
  }

  /// The only request went to [url].
  void thenTheRequestWentTo(String url) {
    expect(_server.requests, [Uri.parse(url)]);
  }

  /// The only request was a `POST` of [body], as JSON.
  void thenThePostCarried(Map<String, Object?> body) =>
      _thenTheRequestCarried('POST', body);

  /// The only request was a `PUT` of [body], as JSON.
  void thenThePutCarried(Map<String, Object?> body) =>
      _thenTheRequestCarried('PUT', body);

  void _thenTheRequestCarried(String method, Map<String, Object?> body) {
    final request = _server.lastRequest;
    expect(request?.method, method);
    expect(request?.contentType, Headers.jsonContentType);
    expect(request?.data, body);
  }

  /// The request carried [token] as its bearer token (RFC 6750).
  void thenTheRequestCarriedTheToken(String token) {
    expect(
      _server.lastRequest?.headers[DioApiClient.authorization],
      'Bearer $token',
    );
  }

  /// The request carried no token.
  void thenTheRequestCarriedNoToken() {
    expect(
      _server.lastRequest?.headers,
      isNot(contains(DioApiClient.authorization)),
    );
  }

  /// The device no longer keeps a session (SEC-MOB-04).
  void thenTheSessionIsForgotten() {
    expect(_sessions.session, isNull);
  }

  /// The device still keeps [session].
  void thenTheSessionIsStill(Session session) {
    expect(_sessions.session, session);
  }

  /// No request went out.
  void thenNothingWasSent() {
    expect(_server.requests, isEmpty);
  }

  /// The `when…` failed with a [NetworkException] before the client read
  /// the whole answer: it did not keep a large one in memory.
  void thenItGaveUpBeforeTheEnd() {
    // The answer came from the server, so it is a `timeout` (D-211).
    thenItFailsWithANetworkException(timeout: true);
    expect(_server.piecesRead, lessThan(_sent));
  }

  /// The `when…` failed with a [NetworkException] that says whether it
  /// [timeout] and what it asks to wait, [retryAfter] (D-182 to D-184).
  void thenItFailsWithANetworkException({
    bool timeout = false,
    Duration? retryAfter,
  }) {
    final error = _expectError<NetworkException>();
    expect((error.timeout, error.retryAfter), (timeout, retryAfter));
  }

  /// The `when…` failed because the session expired (SEC-MOB-04).
  void thenItFailsWithAnExpiredSession() {
    _expectError<SessionExpiredException>();
  }

  /// The `when…` failed with a conflict of [code].
  void thenItFailsWithAConflict(String code) {
    expect(_expectError<ConflictException>().code, code);
  }

  /// The `when…` failed because of [fields], the `code` of each one by its
  /// JSON pointer.
  void thenItFailsWithInvalidFields(Map<String, String> fields) {
    expect(_expectError<ValidationException>().fields, fields);
  }

  /// The `when…` failed with an error of the whole form, [code], that names
  /// no field (D-210).
  void thenItFailsWithAnErrorOfTheForm(String code) {
    expect(_expectError<ValidationException>().fields, {'': code});
  }

  /// The `when…` was refused as a programming error.
  void thenItIsRefused() {
    _errorExpected = true;
    expect(_error, isArgumentError);
  }

  T _expectError<T extends AppException>() {
    _errorExpected = true;
    return switch (_error) {
      final T error => error,
      final other => fail('Expected a $T, but the when… gave $other'),
    };
  }

  void _end() {
    if (_error != null && !_errorExpected) {
      fail('The when… failed and no then… expected it: $_error');
    }
  }

  ApiClientTestApi _given(void Function() step) {
    _before();
    step();
    return this;
  }

  void _before() {
    if (_acted) {
      throw StateError('a test has a single when… (Khorikov, p. 43-44)');
    }
  }

  static const _closedBeforeAnswering =
      'Connection closed before full header was received';

  void _expectNoError() {
    expect(_error, isNull, reason: 'the when… failed: $_error');
  }
}

/// What a request is doing when it runs out of time.
enum RequestPhase {
  /// Connecting to the server.
  connecting,

  /// Sending the request.
  sending,

  /// Waiting for the answer to start.
  waitingForTheAnswer,
}
