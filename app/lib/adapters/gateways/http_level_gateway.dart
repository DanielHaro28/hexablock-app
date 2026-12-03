import 'package:hexa_application/hexa_application.dart';

import '../mappers/level_mapper.dart';
import 'api_client.dart';

/// The levels the server publishes, read from `GET /v1/levels` of the
/// contract (`listLevelChanges`, RN-COM-77, D-48) through the [ApiClient]
/// (ADR-001, D-203).
///
/// It always asks for pages of [LevelPage.maxLevels]. Before it builds the
/// [LevelPage] it checks that the answer is a `LevelPage` of the contract:
/// only `levels` and `nextCursor`, at most [LevelPage.maxLevels] levels and
/// a cursor of 1 to [LevelPage.maxCursorLength] letters, digits, `_` or `-`.
/// If it is not, it throws a `NetworkException`, the same as an answer it
/// cannot use (D-204). Each level is read with [LevelMapper]: one that does
/// not follow the common part of the contract is only counted in
/// [LevelPage.rejected], and the rest of the page goes on (D-200,
/// SEC-MOB-06).
final class HttpLevelGateway implements ILevelGateway {
  /// The levels published on the API that [_api] reaches.
  const HttpLevelGateway(this._api);

  final ApiClient _api;

  /// The path of the levels in the contract.
  static const path = '/v1/levels';

  static final _cursor = RegExp(r'^[A-Za-z0-9_-]+$');

  static const _levels = LevelMapper();

  @override
  Future<LevelPage> fetchPublished(GameKey game, {String? since}) async {
    final answer = await _api.getJson(
      path,
      query: {
        'gameId': game.gameId,
        'topology': game.topologyId,
        'limit': '${LevelPage.maxLevels}',
        // A cursor the server could not have sent, as a database edited by
        // hand would keep it, is not sent: the first page comes instead,
        // and the use case only keeps a level that is new or has a higher
        // version (RN-COM-72, D-204).
        if (since != null && _isCursor(since)) 'cursor': since,
      },
    );
    return switch (answer) {
      final Map<Object?, Object?> page &&
              {
                'levels': final List<Object?> levels,
                'nextCursor': final String next,
              }
          when page.length == 2 &&
              levels.length <= LevelPage.maxLevels &&
              _isCursor(next) =>
        _page(levels, next),
      _ => throw const NetworkException(),
    };
  }

  static bool _isCursor(String cursor) =>
      cursor.length <= LevelPage.maxCursorLength && _cursor.hasMatch(cursor);

  static LevelPage _page(List<Object?> items, String nextCursor) {
    final levels = <LevelDefinition>[];
    var rejected = 0;
    for (final item in items) {
      if (_read(item) case final level?) {
        levels.add(level);
      } else {
        rejected++;
      }
    }
    return LevelPage(
      levels: levels,
      rejected: rejected,
      nextCursor: nextCursor,
    );
  }

  static LevelDefinition? _read(Object? item) {
    if (item is! Map<String, Object?>) return null;
    try {
      return _levels.fromJson(item);
    } on FormatException {
      return null;
    }
  }
}
