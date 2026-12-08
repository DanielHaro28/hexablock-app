import 'game_keys.dart';

/// How a ranking orders its entries (the `kind` of the contract, which
/// the gateway reads). The use cases never ask which variant it is
/// (RNF-07): the screen shows the results each kind orders by.
enum LeaderboardKind {
  /// By best score (RN-COM-101).
  highScore,

  /// One level, by stars, then time, then moves (RN-COM-102).
  levelByStars,

  /// One level, by moves, then score (RN-COM-103).
  levelByMoves,

  /// A game played by levels, without a level: by completed levels, and
  /// total stars where the levels give stars (RN-COM-104).
  completedLevels,
}

/// Which ranking the player asks for (NAV-07, RF-74): the one of [game],
/// or of one of its levels, a page at a time.
final class LeaderboardQuery {
  /// The ranking of [game], or of its level [levelId], from [offset] and
  /// with at most [limit] entries.
  ///
  /// Throws an [ArgumentError] if [limit] is not between 1 and [maxLimit]
  /// or [offset] is not between 0 and [maxOffset]: the screen asks for
  /// fixed pages, so that is a programming error.
  LeaderboardQuery(
    this.game, {
    this.levelId,
    this.limit = defaultLimit,
    this.offset = 0,
  }) {
    RangeError.checkValueInInterval(limit, 1, maxLimit, 'limit');
    RangeError.checkValueInInterval(offset, 0, maxOffset, 'offset');
  }

  /// The entries of a page when the screen does not say (the contract's
  /// default).
  static const defaultLimit = 20;

  /// The most entries the API gives in one page.
  static const maxLimit = 100;

  /// The farthest page the API gives (`Offset` in `openapi.yaml`).
  static const maxOffset = 100000;

  /// The variant and the cell shape (rankings are split by shape, D-27).
  final GameKey game;

  /// The level, in a variant played by levels, or `null` for the ranking
  /// of the whole variant.
  final String? levelId;

  /// The most entries of the page.
  final int limit;

  /// How many entries come before the page.
  final int offset;

  @override
  bool operator ==(Object other) =>
      other is LeaderboardQuery &&
      other.game == game &&
      other.levelId == levelId &&
      other.limit == limit &&
      other.offset == offset;

  @override
  int get hashCode => Object.hash(game, levelId, limit, offset);

  @override
  String toString() =>
      'LeaderboardQuery($game, levelId: $levelId, limit: $limit, '
      'offset: $offset)';
}

/// One position of a ranking (RN-COM-106): the rank and the display name,
/// never an email nor an id (SEC-API-03), and the results its [kind] of
/// ranking orders by. A result the ranking does not use is `null`.
final class LeaderboardEntry {
  /// The player [displayName] at [rank], with the results that count.
  const LeaderboardEntry({
    required this.rank,
    required this.displayName,
    this.score,
    this.stars,
    this.time,
    this.moves,
    this.completedLevels,
    this.totalStars,
  });

  /// The position, from 1. Unique: a tie goes to whoever got it first
  /// (RN-COM-105).
  final int rank;

  /// The public name of the player (RN-COM-109).
  final String displayName;

  /// The best score.
  final int? score;

  /// The stars of a level (1 to 3).
  final int? stars;

  /// How long the best attempt took.
  final Duration? time;

  /// The moves of the best attempt.
  final int? moves;

  /// How many levels the player completed.
  final int? completedLevels;

  /// The stars of every level together.
  final int? totalStars;

  @override
  bool operator ==(Object other) =>
      other is LeaderboardEntry &&
      other.rank == rank &&
      other.displayName == displayName &&
      other.score == score &&
      other.stars == stars &&
      other.time == time &&
      other.moves == moves &&
      other.completedLevels == completedLevels &&
      other.totalStars == totalStars;

  @override
  int get hashCode => Object.hash(
    rank,
    displayName,
    score,
    stars,
    time,
    moves,
    completedLevels,
    totalStars,
  );

  @override
  String toString() => 'LeaderboardEntry($rank, $displayName)';
}

/// One page of a ranking (RF-74, RN-COM-100 to 107).
final class LeaderboardPage {
  /// The page of the ranking of [query] ordered as [kind] says: [entries]
  /// from the API, out of [total], and the player's own position [me] if
  /// they are signed in and ranked (RN-COM-106). It is [cached] when the
  /// API could not be reached and this is the last page downloaded
  /// (D-212).
  LeaderboardPage({
    required this.query,
    required this.kind,
    required this.total,
    required List<LeaderboardEntry> entries,
    this.me,
    this.cached = false,
  }) : entries = List.unmodifiable(entries);

  /// What was asked for.
  final LeaderboardQuery query;

  /// How the entries are ordered.
  final LeaderboardKind kind;

  /// How many players the whole ranking has.
  final int total;

  /// The positions of the page, in order.
  final List<LeaderboardEntry> entries;

  /// The player's own position, even outside the page, or `null` for a
  /// guest or a player without a result (RN-COM-106, RN-COM-107).
  final LeaderboardEntry? me;

  /// Whether the API could not be reached and this is the last page
  /// downloaded for [query]: the screen shows it with a notice (NAV-07,
  /// D-212). A page from the API is never [cached].
  final bool cached;

  /// This same page, marked as the last one downloaded ([cached]).
  LeaderboardPage asCached() => LeaderboardPage(
    query: query,
    kind: kind,
    total: total,
    entries: entries,
    me: me,
    cached: true,
  );

  @override
  bool operator ==(Object other) =>
      other is LeaderboardPage &&
      other.query == query &&
      other.kind == kind &&
      other.total == total &&
      other.me == me &&
      other.cached == cached &&
      _sameEntries(other.entries, entries);

  @override
  int get hashCode =>
      Object.hash(query, kind, total, me, cached, Object.hashAll(entries));

  @override
  String toString() =>
      'LeaderboardPage(${query.game}, ${kind.name}, ${entries.length} of '
      '$total${cached ? ', cached' : ''})';

  static bool _sameEntries(List<LeaderboardEntry> a, List<LeaderboardEntry> b) {
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }
}
