/// The HexaBlock API as every gateway sees it (ADR-001: dio wrapped in an
/// Adapter, D-203).
///
/// A gateway only names a path of the contract (`docs/contracts/`) and its
/// query, and reads the JSON that comes back: it never sees dio, the base
/// URL, the time limits nor the size limit. The implementation translates
/// every error into the `AppException` of ARQ-03 §2 (D-39, D-161, D-204):
///
/// - no network, a refused connection or a broken certificate, a 5xx, a
///   status the app does not expect, or an answer that is too large or is
///   not JSON: a `NetworkException`;
/// - a request that timed out: a `NetworkException` with `timeout`;
/// - 429: a `NetworkException` with what `Retry-After` asked to wait
///   (`Duration.zero` if it is missing or cannot be read, D-183);
/// - 401: a `SessionExpiredException`;
/// - 409: a `ConflictException` with the `code` of the Problem Details;
/// - 400: a `ValidationException` with the `code` of each field.
///
/// The gateway still checks that the JSON follows the contract of its own
/// answer, and throws a `NetworkException` if it does not (D-204).
abstract interface class ApiClient {
  /// The JSON body of a successful `GET` of [path] with [query].
  ///
  /// [path] is a path of the contract, such as `/v1/levels`: it starts with
  /// a single `/` and has no scheme, host, query nor fragment, or this
  /// throws an [ArgumentError] (a programming error).
  Future<Object?> getJson(String path, {Map<String, String> query});

  /// Closes the connections the client keeps open, when the app's
  /// dependencies are disposed. A gateway never calls it.
  void close();
}
