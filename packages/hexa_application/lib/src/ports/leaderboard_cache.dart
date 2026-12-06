import '../leaderboard.dart';

/// The last ranking page downloaded for each query, so the ranking can
/// still be shown without a connection (NAV-07, D-212).
///
/// It never throws: a cache that cannot read answers `null`, and one that
/// cannot write forgets the page. Losing it only means the screen shows the
/// failure instead of an old page.
abstract interface class ILeaderboardCache {
  /// The last page downloaded for [query], or `null` if there is none.
  Future<LeaderboardPage?> read(LeaderboardQuery query);

  /// Keeps [page] as the last one downloaded for [query], in place of the
  /// one before.
  Future<void> write(LeaderboardQuery query, LeaderboardPage page);
}
