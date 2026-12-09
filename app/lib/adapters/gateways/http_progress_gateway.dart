import 'package:hexa_application/hexa_application.dart';

import '../mappers/progress_mapper.dart';
import 'api_client.dart';

/// The progress of the account in the API (`syncProgress` and
/// `getMyProgress` of `openapi.yaml`, RN-COM-83 to 86, 90), through
/// [ApiClient] (D-203).
///
/// The token goes out with the request when there is a session; a 401
/// forgets it and comes out as a `SessionExpiredException` (RN-COM-87). An
/// answer the [ProgressMapper] does not take is a `NetworkException` with
/// `timeout`, like any answer the app cannot use (D-204, SEC-MOB-06): the
/// results stay pending.
final class HttpProgressGateway implements IProgressGateway {
  /// The gateway over [_api].
  const HttpProgressGateway(this._api);

  final ApiClient _api;

  static const _mapper = ProgressMapper();

  @override
  Future<GameProgress> push(GameProgress update) async {
    final body = await _api.putJson(
      '/v1/me/progress/${Uri.encodeComponent(update.gameId)}',
      _mapper.updateOf(update),
      authenticated: true,
    );
    return _mapper.readAnswer(body, update) ??
        (throw const NetworkException(timeout: true));
  }

  @override
  Future<List<GameProgress>> pullAll() async =>
      _mapper.readAll(
        await _api.getJson('/v1/me/progress', authenticated: true),
      ) ??
      (throw const NetworkException(timeout: true));
}
