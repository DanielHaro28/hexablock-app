import 'package:hexa_application/hexa_application.dart';

import '../mappers/leaderboard_mapper.dart';
import 'api_client.dart';

/// The rankings of the API, read from `GET /v1/leaderboard/{gameId}` of the
/// contract (`getLeaderboard`, RN-COM-100 to 107) through the [ApiClient]
/// (D-203).
///
/// The [ApiClient] sends the token of the session if there is one, so the
/// page carries the player's own position (RN-COM-106). An answer that is
/// not a page of the contract, or is the page of another ranking, is a
/// `NetworkException` with `timeout`, as any answer the app cannot use
/// (D-204, D-211).
final class HttpLeaderboardGateway implements ILeaderboardGateway {
  /// The rankings of the API that [_api] reaches.
  const HttpLeaderboardGateway(this._api);

  final ApiClient _api;

  static const _pages = LeaderboardMapper();

  /// The path of the ranking of [gameId] in the contract.
  static String pathOf(String gameId) =>
      '/v1/leaderboard/${Uri.encodeComponent(gameId)}';

  @override
  Future<LeaderboardPage> fetch(LeaderboardQuery query) async {
    final answer = await _api.getJson(
      pathOf(query.game.gameId),
      query: {
        'topology': query.game.topologyId,
        if (query.levelId case final levelId?) 'levelId': levelId,
        'limit': '${query.limit}',
        'offset': '${query.offset}',
      },
      // Public, and with the token the answer brings the player's `me`.
      authenticated: true,
    );
    return _pages.read(answer, query) ??
        (throw const NetworkException(timeout: true));
  }
}
