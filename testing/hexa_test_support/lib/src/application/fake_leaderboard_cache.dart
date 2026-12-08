import 'package:hexa_application/hexa_application.dart';

/// The last ranking pages, in memory for tests (D-56): a page per query,
/// as `ILeaderboardCache` promises.
final class FakeLeaderboardCache implements ILeaderboardCache {
  final Map<LeaderboardQuery, LeaderboardPage> _pages = {};

  /// The pages kept, by the query that asked for them.
  Map<LeaderboardQuery, LeaderboardPage> get pages => Map.unmodifiable(_pages);

  /// Keeps [page] for [query] at once, as if the app had downloaded it
  /// before the test.
  void keep(LeaderboardQuery query, LeaderboardPage page) =>
      _pages[query] = page;

  @override
  Future<LeaderboardPage?> read(LeaderboardQuery query) async => _pages[query];

  @override
  Future<void> write(LeaderboardQuery query, LeaderboardPage page) async =>
      keep(query, page);
}
