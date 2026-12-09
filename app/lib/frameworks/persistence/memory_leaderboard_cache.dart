import 'package:hexa_application/hexa_application.dart';

/// The last ranking pages, in memory while the app is open (D-212).
///
/// It keeps at most [maxPages] pages: when one more comes, it forgets the
/// one used longest ago, read or written. Nothing survives closing the app;
/// keeping them in Drift would be another implementation of
/// [ILeaderboardCache] (option B of D-212), and nothing else would change.
final class MemoryLeaderboardCache implements ILeaderboardCache {
  /// The most pages it keeps. A page has at most 100 entries, so they fit
  /// in a few hundred kilobytes.
  static const maxPages = 50;

  // A map keeps its keys in the order they were inserted: the first one is
  // the one used longest ago.
  final Map<LeaderboardQuery, LeaderboardPage> _pages = {};

  var _generation = 0;

  @override
  int get generation => _generation;

  @override
  Future<LeaderboardPage?> read(LeaderboardQuery query) async {
    final page = _pages.remove(query);
    if (page != null) _pages[query] = page;
    return page;
  }

  @override
  Future<void> write(
    LeaderboardQuery query,
    LeaderboardPage page,
    int generation,
  ) async {
    if (generation != _generation) return;
    _pages
      ..remove(query)
      ..[query] = page;
    if (_pages.length > maxPages) _pages.remove(_pages.keys.first);
  }

  /// Forgets every page, as when the active profile changes: a page keeps
  /// the `me` of the profile that downloaded it (H-04, RN-COM-106). A page
  /// asked for before is not kept when it comes (D-246).
  void clear() {
    _pages.clear();
    _generation++;
  }
}
