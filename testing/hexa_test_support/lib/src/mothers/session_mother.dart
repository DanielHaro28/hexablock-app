import 'package:hexa_application/hexa_application.dart';

/// Account sessions for the tests, built in one place (D-176; Khorikov,
/// p. 45).
///
/// The token is not a JWT: no test reads it, and no real token goes into a
/// test (SEC-AGT-09).
abstract final class SessionMother {
  /// The token of the sessions of the tests.
  static const token = 'test-access-token';

  /// When the sessions of the tests expire, unless a test says otherwise.
  static final DateTime expiry = DateTime.utc(2026, 12, 14, 12);

  /// A session with [accessToken] that expires [at] ([expiry] by default).
  static Session of({String accessToken = token, DateTime? at}) =>
      Session(accessToken: accessToken, expiresAt: at ?? expiry);
}
