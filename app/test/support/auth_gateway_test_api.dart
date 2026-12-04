import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hexa_application/hexa_application.dart';
import 'package:hexa_test_support/hexa_test_support.dart';
import 'package:hexablock_app/adapters/gateways/http_auth_gateway.dart';
import 'package:hexablock_app/frameworks/network/api_client.dart';

import 'auth_response_mother.dart';
import 'fake_api.dart';

/// The accounts of the API through `HttpAuthGateway`, as a test sees it
/// (D-176, ESTRATEGIA-PRUEBAS §5.1).
///
/// `given…` sets what the API answers and returns this API so the calls
/// chain; `when…` asks for one account; `then…` checks what the request
/// carried and what came back or was thrown. The clock reads [now], so a
/// session of 24 h ends at [SessionMother.expiry]. The API is a fake
/// adapter of dio: no test touches the network.
final class AuthGatewayTestApi {
  /// When the account is created in the tests.
  static final DateTime now = SessionMother.expiry.subtract(
    const Duration(days: 1),
  );

  final _api = FakeApi();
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
    _api.answer = (_) => ResponseBody.fromString(
      jsonEncode(answer),
      201,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
    return this;
  }

  /// The API refuses with [status] and [problem] as its Problem Details.
  AuthGatewayTestApi givenTheApiRefuses(
    int status,
    Map<String, Object?> problem,
  ) {
    _api.answer = (_) => ResponseBody.fromString(
      jsonEncode(problem),
      status,
      headers: {
        Headers.contentTypeHeader: ['application/problem+json'],
      },
    );
    return this;
  }

  /// The player asks for [AccountMother.newAccount].
  Future<void> whenThePlayerRegisters() async {
    final client = createApiClient(
      baseUrl: 'https://api.hexablock.test',
      sessions: InMemorySessionStore(),
    )..httpClientAdapter = _api;
    addTearDown(client.close);
    final gateway = HttpAuthGateway(client, FakeClock(startDate: now));
    try {
      _answer = await gateway.register(AccountMother.newAccount());
    } on Object catch (error) {
      _error = error;
    }
  }

  /// The request was a `POST` to [path].
  void thenTheRequestWentTo(String path) {
    expect(_api.request?.method, 'POST');
    expect(_api.request?.uri.path, path);
  }

  /// The request carried [body].
  void thenTheRequestCarried(Map<String, Object?> body) {
    expect(_api.request?.data, body);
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

  /// The answer did not follow the contract: a [FormatException] that does
  /// not show the token was thrown, so it ends as an `UnexpectedFailure`.
  void thenTheAnswerIsNotUnderstood() {
    expect(
      _error,
      isA<FormatException>().having(
        (error) => error.toString(),
        'message',
        isNot(contains('$_token')),
      ),
    );
  }
}
