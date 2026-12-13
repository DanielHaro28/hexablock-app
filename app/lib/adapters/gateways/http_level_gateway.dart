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
/// SEC-MOB-06). A kept cursor that the server refuses (a 400 on `/cursor`,
/// as after a change in how it writes them) is asked again as the first
/// page, once, so the device never stays stuck on it (D-204).
final class HttpLevelGateway implements ILevelGateway {
  /// The levels published on the API that [_api] reaches, read with
  /// [_levels].
  const HttpLevelGateway(this._api, this._levels);

  final ApiClient _api;
  final LevelMapper _levels;

  /// The path of the levels in the contract.
  static const path = '/v1/levels';

  /// The JSON pointer of the cursor in a 400 of `GET /v1/levels`.
  static const cursorField = '/cursor';

  static final _cursor = RegExp(r'^[A-Za-z0-9_-]+$');

  @override
  Future<LevelPage> fetchPublished(GameKey game, {String? since}) async {
    // A cursor the server could not have sent, as a database edited by
    // hand would keep it, is not sent: the first page comes instead, and
    // the use case only keeps a level that is new or has a higher version
    // (RN-COM-72, D-204).
    final cursor = since != null && _isCursor(since) ? since : null;
    try {
      return await _fetch(game, cursor);
    } on ValidationException catch (error) {
      if (cursor == null || !error.fields.containsKey(cursorField)) rethrow;
      // The server cannot read the cursor it gave before: without this,
      // every download would send it again and fail the same way.
      return _fetch(game, null);
    }
  }

  Future<LevelPage> _fetch(GameKey game, String? cursor) async {
    final answer = await _api.getJson(
      path,
      query: {
        'gameId': game.gameId,
        'topology': game.topologyId,
        'limit': '${LevelPage.maxLevels}',
        if (cursor != null) 'cursor': cursor,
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
      // The answer came from the server, so it is a `timeout` (D-211).
      _ => throw const NetworkException(timeout: true),
    };
  }

  static bool _isCursor(String cursor) =>
      cursor.length <= LevelPage.maxCursorLength && _cursor.hasMatch(cursor);

  LevelPage _page(List<Object?> items, String nextCursor) {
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

  LevelDefinition? _read(Object? item) {
    if (item is! Map<String, Object?>) return null;
    try {
      return _levels.fromJson(item);
    } on FormatException {
      return null;
    }
  }
}
