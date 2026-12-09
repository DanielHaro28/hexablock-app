import 'package:hexa_application/hexa_application.dart';

/// The last ranking pages, in memory for tests (D-56): a page per query,
/// as `ILeaderboardCache` promises.
final class FakeLeaderboardCache implements ILeaderboardCache {
  final Map<LeaderboardQuery, LeaderboardPage> _pages = {};

  var _generation = 0;

  /// The pages kept, by the query that asked for them.
  Map<LeaderboardQuery, LeaderboardPage> get pages => Map.unmodifiable(_pages);

  /// Keeps [page] for [query] at once, as if the app had downloaded it
  /// before the test.
  void keep(LeaderboardQuery query, LeaderboardPage page) =>
      _pages[query] = page;

  /// Forgets every page, as the app does when the active profile changes
  /// (H-04, D-246).
  void forget() {
    _pages.clear();
    _generation++;
  }

  @override
  int get generation => _generation;

  @override
  Future<LeaderboardPage?> read(LeaderboardQuery query) async => _pages[query];

  @override
  Future<void> write(
    LeaderboardQuery query,
    LeaderboardPage page,
    int generation,
  ) async {
    if (generation == _generation) keep(query, page);
  }
}
