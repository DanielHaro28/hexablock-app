import 'dart:convert';

import 'package:hexa_application/hexa_application.dart';

import 'api_client.dart';

/// The accounts of the API over HTTP (ARQ-03 §4, API-01, API-02).
///
/// What the API refuses comes from [ApiClient] as the [AppException] of
/// ARQ-03 §2. An answer that does not follow the contract is a
/// `NetworkException` with `timeout`, like any other answer the app cannot
/// use (D-204, D-211): the account may exist, so `Register` does not send
/// it again (D-184). A wrong email or password at login comes from
/// [ApiClient] as an error of the whole form (D-210).
final class HttpAuthGateway implements IAuthGateway {
  /// The accounts of the API that [_api] talks to, with sessions that start
  /// at the time of [_clock].
  HttpAuthGateway(this._api, this._clock);

  final ApiClient _api;
  final IClock _clock;

  @override
  Future<SignedIn> register(NewAccount account) async {
    final body = await _api.postJson('/v1/auth/register', {
      'email': account.email,
      'password': account.password,
      'displayName': account.displayName,
    });
    return _signedIn(body);
  }

  @override
  Future<SignedIn> login(Credentials credentials) async {
    final body = await _api.postJson('/v1/auth/login', {
      'email': credentials.email,
      'password': credentials.password,
    });
    return _signedIn(body);
  }

  SignedIn _signedIn(Object? body) =>
      _signedInOf(body, now: _clock.now()) ??
      (throw const NetworkException(timeout: true));
}

/// The [SignedIn] of an `AuthResponse` of the contract received at [now],
/// or `null` if [body] is not one.
///
/// - The session ends `expiresIn` seconds after [now], so no layer reads
///   the `exp` of the token (D-44, D-174).
/// - The account is the `sub` of the token: the id of its local profile
///   (ARQ-04 §2). The token is only read, never checked: the API checks it
///   on every request, and a wrong one is a 401 (SEC-MOB-04).
SignedIn? _signedInOf(Object? body, {required DateTime now}) => switch (body) {
  {
    'accessToken': final String token,
    'tokenType': 'Bearer',
    'expiresIn': final int seconds,
    'displayName': final String displayName,
  }
      when seconds > 0 =>
    switch (_subjectOf(token)) {
      final String subject => SignedIn(
        account: ProfileId(subject),
        displayName: displayName,
        session: Session(
          accessToken: token,
          expiresAt: now.toUtc().add(Duration(seconds: seconds)),
        ),
      ),
      null => null,
    },
  _ => null,
};

/// The `sub` of the payload of the JWT [token], or `null` if it has none.
String? _subjectOf(String token) {
  final parts = token.split('.');
  if (parts.length != 3) return null;
  try {
    final payload = utf8.decode(
      base64Url.decode(base64Url.normalize(parts[1])),
    );
    return switch (jsonDecode(payload)) {
      {'sub': final String subject} when subject.isNotEmpty => subject,
      _ => null,
    };
  } on FormatException {
    return null;
  }
}
