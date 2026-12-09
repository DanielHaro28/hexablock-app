/// The HexaBlock API as every gateway sees it (ADR-001: dio wrapped in an
/// Adapter, D-203).
///
/// A gateway only names a path of the contract (`docs/contracts/`) and its
/// query or body, and reads the JSON that comes back: it never sees dio,
/// the base URL, the time limits, the size limit nor the session token
/// (SEC-MOB-01). The implementation translates
/// every error into the `AppException` of ARQ-03 §2 (D-39, D-161, D-204):
///
/// - a request that never went out (no network, a connection that does not
///   open in time, a broken certificate): a `NetworkException`;
/// - a request that went out and may have reached the server (it timed
///   out, the connection broke, or the server answered a 5xx, a status the
///   app does not expect, or an answer that is too large or is not JSON):
///   a `NetworkException` with `timeout`, so `Register` and `Login` do not
///   send it again (D-184, D-211);
/// - 429: a `NetworkException` with what `Retry-After` asked to wait
///   (`Duration.zero` if it is missing or cannot be read, D-183);
/// - 401 `invalid-credentials` of a login: a `ValidationException` of the
///   whole form, with the empty pointer (D-210);
/// - any other 401: a `SessionExpiredException`, and the session it sent is
///   forgotten (SEC-MOB-04);
/// - 409: a `ConflictException` with the `code` of the Problem Details;
/// - 400: a `ValidationException` with the `code` of each field.
///
/// The session token goes only with the requests that ask for it with
/// `authenticated`: the operations that carry `bearerAuth` in the contract
/// (`/v1/me/*` and the ranking, for its `me`). A public one, such as
/// `/v1/auth/login` or `/v1/levels`, never takes it off the device
/// (SEC-MOB-01, #283).
///
/// The gateway still checks that the JSON follows the contract of its own
/// answer, and throws a `NetworkException` if it does not (D-204).
abstract interface class ApiClient {
  /// The JSON body of a successful `GET` of [path] with [query].
  ///
  /// [path] is a path of the contract, such as `/v1/levels`: it starts with
  /// a single `/` and has no scheme, host, query nor fragment, or this
  /// throws an [ArgumentError] (a programming error). With [authenticated]
  /// it carries the session token, if there is a session.
  Future<Object?> getJson(
    String path, {
    Map<String, String> query,
    bool authenticated,
  });

  /// The JSON body of a successful `POST` of [body], as JSON, to [path]
  /// (API-01, API-02).
  ///
  /// [path] and [authenticated] follow the same rules as in [getJson].
  Future<Object?> postJson(
    String path,
    Map<String, Object?> body, {
    bool authenticated,
  });

  /// The JSON body of a successful `PUT` of [body], as JSON, to [path]
  /// (API-03).
  ///
  /// [path] and [authenticated] follow the same rules as in [getJson].
  Future<Object?> putJson(
    String path,
    Map<String, Object?> body, {
    bool authenticated,
  });

  /// Closes the connections the client keeps open, when the app's
  /// dependencies are disposed. A gateway never calls it.
  void close();
}
