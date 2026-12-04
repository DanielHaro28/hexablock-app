import 'dart:convert';
import 'dart:io';

/// Error answers of the API as the contract writes them, Problem Details
/// (RFC 9457, D-51), built in one place (D-176; Khorikov, p. 45).
///
/// They are the examples of `docs/contracts/examples/` (D-23); a problem
/// without an example file is one of them with another status and code,
/// as the contract defines it. Each method gives a new map. The files are
/// read from the folder the tests run in, `app/`.
abstract final class ProblemJsonMother {
  static const _examples = '../docs/contracts/examples';

  /// `validation-failed`: a 400 with two fields that failed, `/displayName`
  /// and `/password`, both `too-short`.
  static Map<String, Object?> validationFailed() =>
      _read('$_examples/validation-failed.problem.json');

  /// `too-many-requests`: a 429 (SEC-API-04).
  static Map<String, Object?> tooManyRequests() =>
      _read('$_examples/too-many-requests.problem.json');

  /// `display-name-taken`: a 409 (RN-COM-109).
  static Map<String, Object?> displayNameTaken() =>
      _read('$_examples/display-name-taken.problem.json');

  /// The 400 of a password on a public list of common passwords (D-52):
  /// [validationFailed] with only that error.
  static Map<String, Object?> passwordTooCommon() =>
      validationFailed()
        ..['errors'] = [
          {'pointer': '/password', 'code': 'too-common'},
        ];

  /// `unauthorized`: a 401 to a missing, expired or altered token.
  static Map<String, Object?> unauthorized() =>
      _as(tooManyRequests(), 401, 'unauthorized', 'Unauthorized');

  /// `invalid-credentials`: the 401 of a login with a wrong email or
  /// password.
  static Map<String, Object?> invalidCredentials() =>
      _as(tooManyRequests(), 401, 'invalid-credentials', 'Invalid credentials');

  /// `implausible-result`: a 400 without `errors`, to a synced result the
  /// server does not believe.
  static Map<String, Object?> implausibleResult() =>
      _as(tooManyRequests(), 400, 'implausible-result', 'Implausible result');

  /// `internal-error`: a 500.
  static Map<String, Object?> internalError() =>
      _as(tooManyRequests(), 500, 'internal-error', 'Internal error');

  /// `service-unavailable`: a 503, when the database is not reachable.
  static Map<String, Object?> serviceUnavailable() =>
      _as(tooManyRequests(), 503, 'service-unavailable', 'Service unavailable');

  /// `not-found`: a 404.
  static Map<String, Object?> notFound() =>
      _as(tooManyRequests(), 404, 'not-found', 'Not found');

  static Map<String, Object?> _as(
    Map<String, Object?> problem,
    int status,
    String code,
    String title,
  ) => problem
    ..['type'] = 'https://hexablock-api.example/problems/$code'
    ..['title'] = title
    ..['status'] = status
    ..['code'] = code
    ..remove('detail');

  static Map<String, Object?> _read(String path) =>
      switch (jsonDecode(File(path).readAsStringSync())) {
        final Map<String, Object?> json => json,
        _ => throw FormatException('expected a JSON object', path),
      };
}
