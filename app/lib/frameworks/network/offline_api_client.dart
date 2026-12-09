import 'package:hexa_application/hexa_application.dart';

import '../../adapters/gateways/api_client.dart';

/// The API of a build that was given no `API_BASE_URL` (D-207): every
/// request fails with a `NetworkException`, as without connection.
///
/// The app then works offline, as the stories ask when there is no
/// network: the level selection shows the bundled and the downloaded
/// levels (LVL-01). It opens no connection and sends nothing.
final class OfflineApiClient implements ApiClient {
  /// The API that is never reached.
  const OfflineApiClient();

  @override
  Future<Object?> getJson(
    String path, {
    Map<String, String> query = const {},
    bool authenticated = false,
  }) => Future.error(const NetworkException());

  @override
  Future<Object?> postJson(
    String path,
    Map<String, Object?> body, {
    bool authenticated = false,
  }) => Future.error(const NetworkException());

  @override
  Future<Object?> putJson(
    String path,
    Map<String, Object?> body, {
    bool authenticated = false,
  }) => Future.error(const NetworkException());

  /// It keeps no connection: there is nothing to close.
  @override
  void close() {}
}
