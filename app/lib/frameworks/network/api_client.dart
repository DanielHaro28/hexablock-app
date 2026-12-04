import 'package:dio/dio.dart';
import 'package:hexa_application/hexa_application.dart';

/// The address of `hexablock-api`, from `--dart-define=API_BASE_URL` when
/// the app is built: it is not a secret, and nothing else about the API is
/// embedded in the APK (SEC-MOB-02). Empty when the build gives none: the
/// app still plays as a guest (P-08), and every request fails as without
/// network.
const apiBaseUrl = String.fromEnvironment('API_BASE_URL');

/// The HTTP client of the API (ARQ-01-APP §6, ARQ-03 §4): it sends and
/// reads JSON, gives up after the time limits of [ApiTimeouts], and sends
/// the token of the [Session] in [sessions] on every request when there is
/// one ([SessionInterceptor]).
///
/// The gateways (layer 3) use it and turn what it throws into the
/// exceptions of the application (`callApi`, ARQ-03 §2).
Dio createApiClient({
  required String baseUrl,
  required ISessionStore sessions,
}) => Dio(
  BaseOptions(
    baseUrl: baseUrl,
    connectTimeout: ApiTimeouts.connect,
    sendTimeout: ApiTimeouts.transfer,
    receiveTimeout: ApiTimeouts.transfer,
    contentType: Headers.jsonContentType,
    responseType: ResponseType.json,
  ),
)..interceptors.add(SessionInterceptor(sessions));

/// How long a request waits for the API before it gives up.
///
/// A connection that never opened did not reach the server, so it can be
/// tried again; one that timed out while sending or receiving may have
/// reached it (D-184).
abstract final class ApiTimeouts {
  /// To open the connection.
  static const connect = Duration(seconds: 10);

  /// Between two pieces of the request or of the response.
  static const transfer = Duration(seconds: 20);
}

/// Puts the token of the stored [Session] on each request, and clears the
/// session when the API rejects it with a 401 (SEC-MOB-04).
///
/// It does not check whether the session expired: `SessionAspect` does that
/// on the device before the use cases that need an account (D-174), and the
/// server has the last word. A 401 to a request without a token, such as a
/// wrong password, leaves the stored session alone.
final class SessionInterceptor extends Interceptor {
  /// Reads and clears the session in [_sessions].
  SessionInterceptor(this._sessions);

  /// The header that carries the token (RFC 6750).
  static const authorization = 'Authorization';

  final ISessionStore _sessions;

  @override
  Future<void> onRequest(
    RequestOptions options,
    RequestInterceptorHandler handler,
  ) async {
    if (await _sessions.read() case final session?) {
      options.headers[authorization] = 'Bearer ${session.accessToken}';
    }
    handler.next(options);
  }

  @override
  Future<void> onError(
    DioException err,
    ErrorInterceptorHandler handler,
  ) async {
    final rejected =
        err.response?.statusCode == 401 &&
        err.requestOptions.headers.containsKey(authorization);
    if (rejected) {
      try {
        await _sessions.clear();
      } on PersistenceException {
        // The 401 still reaches the use case, which asks to log in again;
        // the next request that the server rejects clears it.
      }
    }
    handler.next(err);
  }
}
