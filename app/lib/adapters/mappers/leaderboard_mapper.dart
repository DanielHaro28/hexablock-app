import 'package:hexa_application/hexa_application.dart';

/// Reads a page of a ranking of the contract
/// (`docs/contracts/schemas/leaderboard.schema.json`, RN-COM-100 to 107)
/// into a [LeaderboardPage].
///
/// It checks what the schema says, and that the page is the one that was
/// asked for, so a ranking that does not follow the contract never reaches
/// the screen (SEC-MOB-06): it gives `null` and never says why, so no value
/// of the answer reaches a log.
final class LeaderboardMapper {
  /// The mapper.
  const LeaderboardMapper();

  static const _pageKeys = {
    'gameId',
    'topology',
    'levelId',
    'kind',
    'total',
    'limit',
    'offset',
    'entries',
    'me',
  };

  static const _entryKeys = {
    'rank',
    'displayName',
    'score',
    'stars',
    'timeMs',
    'moves',
    'completedLevels',
    'totalStars',
  };

  /// `displayName` of `common.schema.json`: 3 to 20 letters (with accented
  /// Latin ones), digits, `_`, `-`, `.` and inner spaces (RN-COM-109).
  static final _displayName = RegExp(
    r'^[A-Za-z0-9À-ÖØ-öø-ÿ_.-][A-Za-z0-9À-ÖØ-öø-ÿ_. -]{1,18}[A-Za-z0-9À-ÖØ-öø-ÿ_.-]$',
  );

  /// The page of [query] in [json], or `null` if [json] is not a page of
  /// the contract or is the page of another ranking.
  LeaderboardPage? read(Object? json, LeaderboardQuery query) {
    if (json is! Map<Object?, Object?> ||
        json.length != _pageKeys.length ||
        !json.keys.every(_pageKeys.contains)) {
      return null;
    }
    if (json['gameId'] != query.game.gameId ||
        json['topology'] != query.game.topologyId ||
        json['levelId'] != query.levelId) {
      return null;
    }
    final kind = _kind(json['kind']);
    final total = _count(json['total']);
    final entries = _entries(json['entries']);
    final me = json['me'];
    final mine = me == null ? null : _entry(me);
    final limit = json['limit'];
    final offset = json['offset'];
    if (kind == null ||
        total == null ||
        entries == null ||
        (me != null && mine == null) ||
        limit is! int ||
        limit < 1 ||
        limit > LeaderboardQuery.maxLimit ||
        _count(offset) == null) {
      return null;
    }
    return LeaderboardPage(
      query: query,
      kind: kind,
      total: total,
      entries: entries,
      me: mine,
    );
  }

  /// The `kind` of the contract (`leaderboard.schema.json`).
  static LeaderboardKind? _kind(Object? json) => switch (json) {
    'highScore' => LeaderboardKind.highScore,
    'fitLevel' => LeaderboardKind.levelByStars,
    'sortLevel' => LeaderboardKind.levelByMoves,
    'levelsGlobal' => LeaderboardKind.completedLevels,
    _ => null,
  };

  static List<LeaderboardEntry>? _entries(Object? json) {
    if (json is! List<Object?> || json.length > LeaderboardQuery.maxLimit) {
      return null;
    }
    final entries = <LeaderboardEntry>[];
    for (final item in json) {
      final entry = _entry(item);
      if (entry == null) return null;
      entries.add(entry);
    }
    return entries;
  }

  static LeaderboardEntry? _entry(Object? json) {
    if (json is! Map<Object?, Object?> ||
        !json.keys.every(_entryKeys.contains)) {
      return null;
    }
    final rank = json['rank'];
    final name = json['displayName'];
    if (rank is! int || rank < 1 || name is! String) return null;
    if (!_displayName.hasMatch(name)) return null;
    final stars = json['stars'];
    if (stars != null && (stars is! int || stars < 1 || stars > 3)) {
      return null;
    }
    final optional = [
      for (final key in const [
        'score',
        'timeMs',
        'moves',
        'completedLevels',
        'totalStars',
      ])
        json[key],
    ];
    if (optional.any((value) => value != null && _count(value) == null)) {
      return null;
    }
    final timeMs = json['timeMs'] as int?;
    return LeaderboardEntry(
      rank: rank,
      displayName: name,
      score: json['score'] as int?,
      stars: stars as int?,
      time: timeMs == null ? null : Duration(milliseconds: timeMs),
      moves: json['moves'] as int?,
      completedLevels: json['completedLevels'] as int?,
      totalStars: json['totalStars'] as int?,
    );
  }

  /// [json] if it is a whole number of at least 0, or `null`.
  static int? _count(Object? json) => json is int && json >= 0 ? json : null;
}
