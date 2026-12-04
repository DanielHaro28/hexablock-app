import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:hexa_application/hexa_application.dart';

import 'api_errors.dart';

/// The accounts of the API over HTTP (ARQ-03 §4, API-01).
///
/// What the API refuses is thrown as the [AppException] of ARQ-03 §2, by
/// [callApi]. An answer that does not follow the contract is a
/// [FormatException], which ends as an `UnexpectedFailure`: the app cannot
/// trust it.
final class HttpAuthGateway implements IAuthGateway {
  /// The accounts of the API that [_api] talks to, with sessions that start
  /// at the time of [_clock].
  HttpAuthGateway(this._api, this._clock);

  final Dio _api;
  final IClock _clock;

  @override
  Future<SignedIn> register(NewAccount account) async {
    final response = await callApi(
      () => _api.post<Object?>(
        '/v1/auth/register',
        data: {
          'email': account.email,
          'password': account.password,
          'displayName': account.displayName,
        },
      ),
    );
    return signedInOf(response.data, now: _clock.now());
  }
}

/// The [SignedIn] of an `AuthResponse` of the contract received at [now].
///
/// - The session ends `expiresIn` seconds after [now], so no layer reads
///   the `exp` of the token (D-44, D-174).
/// - The account is the `sub` of the token: the id of its local profile
///   (ARQ-04 §2). The token is only read, never checked: the API checks it
///   on every request, and a wrong one is a 401 (SEC-MOB-04).
///
/// Throws a [FormatException], without the token in its message, if
/// [body] is not an `AuthResponse`.
SignedIn signedInOf(Object? body, {required DateTime now}) => switch (body) {
  {
    'accessToken': final String token,
    'tokenType': 'Bearer',
    'expiresIn': final int seconds,
    'displayName': final String displayName,
  }
      when seconds > 0 =>
    SignedIn(
      account: ProfileId(_subjectOf(token)),
      displayName: displayName,
      session: Session(
        accessToken: token,
        expiresAt: now.toUtc().add(Duration(seconds: seconds)),
      ),
    ),
  _ => throw const FormatException('The answer is not an AuthResponse'),
};

/// The `sub` of the payload of the JWT [token].
String _subjectOf(String token) {
  final parts = token.split('.');
  if (parts.length == 3) {
    try {
      final payload = utf8.decode(
        base64Url.decode(base64Url.normalize(parts[1])),
      );
      if (jsonDecode(payload) case {'sub': final String subject}
          when subject.isNotEmpty) {
        return subject;
      }
    } on FormatException {
      // The same error as any other token without a subject, below.
    }
  }
  throw const FormatException('The token has no subject');
}
