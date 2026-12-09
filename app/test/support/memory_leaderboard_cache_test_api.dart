import 'package:flutter_test/flutter_test.dart';
import 'package:hexa_application/hexa_application.dart';
import 'package:hexa_test_support/hexa_test_support.dart';
import 'package:hexablock_app/frameworks/persistence/memory_leaderboard_cache.dart';

/// The last ranking pages the app keeps in memory, as a test sees them
/// (D-176, D-212, ESTRATEGIA-PRUEBAS §5.1).
///
/// A test only says what happens: `given…` says what the app kept or read
/// before, in order, and returns this API so the calls chain; `when…` does
/// those steps on the real [MemoryLeaderboardCache] and then reads a page
/// back; `then…` checks what came out.
final class MemoryLeaderboardCacheTestApi {
  final _cache = MemoryLeaderboardCache();
  final _steps = <Future<void> Function()>[];

  LeaderboardPage? _read;

  /// The ranking of [LeaderboardMother.query] from [offset].
  static LeaderboardQuery queryAt(int offset) =>
      LeaderboardMother.query(offset: offset);

  /// The app kept [page] as the last one of [query]
  /// ([LeaderboardMother.query] by default).
  MemoryLeaderboardCacheTestApi givenTheAppKept(
    LeaderboardPage page, [
    LeaderboardQuery? query,
  ]) {
    _steps.add(
      () => _cache.write(
        query ?? LeaderboardMother.query(),
        page,
        _cache.generation,
      ),
    );
    return this;
  }

  /// The app kept one page for each of the [count] offsets from 0, in
  /// order: the page at offset 0 is the one used longest ago.
  MemoryLeaderboardCacheTestApi givenTheAppKeptPages(int count) {
    for (var offset = 0; offset < count; offset++) {
      givenTheAppKept(LeaderboardMother.page(), queryAt(offset));
    }
    return this;
  }

  /// The app read the page of [query] back, which makes it the one used
  /// last.
  MemoryLeaderboardCacheTestApi givenTheAppRead(LeaderboardQuery query) {
    _steps.add(() => _cache.read(query));
    return this;
  }

  /// The app forgot every page, as when the active profile changes (H-04).
  MemoryLeaderboardCacheTestApi givenTheAppForgot() {
    _steps.add(() async => _cache.clear());
    return this;
  }

  /// A page of [LeaderboardMother.query] asked for before the app forgot
  /// its pages came after it (D-246).
  MemoryLeaderboardCacheTestApi givenAPageAskedForBeforeTheAppForgotCame(
    LeaderboardPage page,
  ) {
    _steps.add(() async {
      final generation = _cache.generation;
      _cache.clear();
      await _cache.write(LeaderboardMother.query(), page, generation);
    });
    return this;
  }

  /// The app reads the last page of [query] ([LeaderboardMother.query] by
  /// default).
  Future<void> whenTheAppReads([LeaderboardQuery? query]) async {
    for (final step in _steps) {
      await step();
    }
    _read = await _cache.read(query ?? LeaderboardMother.query());
  }

  /// The app reads back [page].
  void thenTheAppGets(LeaderboardPage page) {
    expect(_read, page);
  }

  /// The app finds no page.
  void thenTheAppGetsNothing() {
    expect(_read, isNull);
  }

  /// The page of [query] is still kept.
  Future<void> thenTheAppStillHas(LeaderboardQuery query) async {
    expect(await _cache.read(query), isNotNull);
  }
}
