import '../leaderboard.dart';

/// The last ranking page downloaded for each query, so the ranking can
/// still be shown without a connection (NAV-07, D-212).
///
/// It never throws: a cache that cannot read answers `null`, and one that
/// cannot write forgets the page. Losing it only means the screen shows the
/// failure instead of an old page.
abstract interface class ILeaderboardCache {
  /// A number that changes each time the cache forgets its pages, as when
  /// the active profile changes (H-04, D-246).
  ///
  /// A caller reads it before asking the API for a page and passes it to
  /// [write], so a page asked for before the cache forgot is not kept.
  int get generation;

  /// The last page downloaded for [query], or `null` if there is none.
  Future<LeaderboardPage?> read(LeaderboardQuery query);

  /// Keeps [page] as the last one downloaded for [query], in place of the
  /// one before, unless the cache forgot its pages after [generation] was
  /// read: that page carries the `me` of a profile that may no longer be
  /// the active one (RN-COM-106, RN-COM-107, D-246).
  Future<void> write(
    LeaderboardQuery query,
    LeaderboardPage page,
    int generation,
  );
}
