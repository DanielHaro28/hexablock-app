import 'package:hexa_application/hexa_application.dart';

/// Last ranking pages kept in memory while the app is open (D-212).
///
/// Keeps at most [maxPages] pages using LRU eviction. Pure Dart with no
/// framework dependency.
final class MemoryLeaderboardCache implements ILeaderboardCache {
  /// Maximum number of cached ranking pages.
  static const maxPages = 50;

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

  /// Forgets every cached page, e.g. when the active profile changes
  /// (H-04, RN-COM-106, D-246).
  void clear() {
    _pages.clear();
    _generation++;
  }
}
