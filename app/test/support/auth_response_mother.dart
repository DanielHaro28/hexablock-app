import 'dart:convert';

import 'package:hexa_test_support/hexa_test_support.dart';

/// The `AuthResponse` of the contract (`openapi.yaml`) for the tests, built
/// in one place (D-176; Khorikov, p. 45).
///
/// The token has the shape of a JWT so the gateway can read its `sub`, but
/// it is invented and unsigned: no real token goes into a test
/// (SEC-AGT-09).
abstract final class AuthResponseMother {
  /// The token of the account of the tests, [AccountMother.id].
  static final String token = tokenWith({'sub': AccountMother.id});

  /// A token whose payload is [payload].
  static String tokenWith(Map<String, Object?> payload) =>
      '${_part({'alg': 'HS256', 'typ': 'JWT'})}.${_part(payload)}'
      '.test-signature';

  /// The answer to an account created or signed in: [token] for
  /// [AccountMother.displayName], valid 24 h (D-44), unless the test says
  /// otherwise.
  static Map<String, Object?> of({
    String? accessToken,
    Object? tokenType = 'Bearer',
    Object? expiresIn = 86400,
    Object? displayName,
    Map<String, Object?> extra = const {},
  }) => {
    'accessToken': accessToken ?? token,
    'tokenType': tokenType,
    'expiresIn': expiresIn,
    'displayName': displayName ?? AccountMother.displayName,
    ...extra,
  };

  static String _part(Map<String, Object?> json) =>
      base64Url.encode(utf8.encode(jsonEncode(json))).replaceAll('=', '');
}
