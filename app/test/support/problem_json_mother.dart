import 'dart:convert';
import 'dart:io';

/// Problem Details as the API writes them (RFC 9457, D-51), built in one
/// place (D-176; Khorikov, p. 45): the examples of `docs/contracts/examples/`
/// (D-23) and versions of them that do not follow the contract.
///
/// Each method gives a new map, so a test can change it without touching
/// another one. The files are read from the folder the tests run in, `app/`.
abstract final class ProblemJsonMother {
  static const _examples = '../docs/contracts/examples';

  /// 400 `validation-failed`: `/displayName` and `/password` are
  /// `too-short`.
  static Map<String, Object?> validationFailed() =>
      _read('$_examples/validation-failed.problem.json');

  /// [validationFailed] with one more entry in `errors`, [error].
  static Map<String, Object?> validationFailedWith(Object? error) {
    final json = validationFailed();
    json['errors'] = [...json['errors']! as List<Object?>, error];
    return json;
  }

  /// 400 `validation-failed` of `GET /v1/levels`: the server cannot read
  /// the `cursor` (`invalid-value`), as `hexablock-api` answers it.
  static Map<String, Object?> invalidCursor() => invalidField('/cursor');

  /// 400 `validation-failed` with only the field [pointer] as
  /// `invalid-value`.
  static Map<String, Object?> invalidField(String pointer) =>
      validationFailed()
        ..['errors'] = [
          {'pointer': pointer, 'code': 'invalid-value'},
        ];

  /// 409 `display-name-taken`.
  static Map<String, Object?> displayNameTaken() =>
      _read('$_examples/display-name-taken.problem.json');

  /// The 400 of a password on a public list of common passwords (D-52):
  /// [validationFailed] with only that error.
  static Map<String, Object?> passwordTooCommon() =>
      validationFailed()
        ..['errors'] = [
          {'pointer': '/password', 'code': 'too-common'},
        ];

  /// [displayNameTaken] without its `code`.
  static Map<String, Object?> displayNameTakenWithoutCode() =>
      displayNameTaken()..remove('code');

  /// 429 `too-many-requests`.
  static Map<String, Object?> tooManyRequests() =>
      _read('$_examples/too-many-requests.problem.json');

  /// 401 `unauthorized`: a token that is missing, expired or altered
  /// (SEC-MOB-04).
  static Map<String, Object?> unauthorized() =>
      _as(tooManyRequests(), 401, 'unauthorized', 'Unauthorized');

  /// 413 `payload-too-large`: the body is over 100 KB (SEC-API-04).
  static Map<String, Object?> payloadTooLarge() =>
      _as(tooManyRequests(), 413, 'payload-too-large', 'Payload too large');

  /// 500 `internal-error`: the details are only in the server log.
  static Map<String, Object?> internalError() =>
      _as(tooManyRequests(), 500, 'internal-error', 'Internal error');

  /// 401 `invalid-credentials`: a login with a wrong email or password
  /// (D-210).
  static Map<String, Object?> invalidCredentials() =>
      _as(tooManyRequests(), 401, 'invalid-credentials', 'Invalid credentials');

  /// [problem] as the one of [status] with [code], as the contract defines
  /// a problem that has no example file.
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
        final Map<String, Object?> json => Map.of(json),
        _ => throw StateError('expected a JSON object'),
      };
}
