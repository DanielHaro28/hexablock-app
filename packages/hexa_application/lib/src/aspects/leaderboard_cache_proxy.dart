import '../either.dart';
import '../errors.dart';
import '../leaderboard.dart';
import '../ports/leaderboard_cache.dart';
import 'aspect.dart';

/// Shows the last ranking downloaded when the API cannot be reached
/// (caching Proxy over `GetLeaderboard`, NAV-07, D-212, ARQ-03 §5.1).
///
/// Each page the API gives goes to [ILeaderboardCache], under the query
/// that asked for it, before it reaches the screen, unless the cache forgot
/// its pages while the request ran (a change of profile, H-04, D-246).
/// When the request ends in a [NetworkFailure] that is not a
/// 429, after the retries, the proxy reads the last page of the same query
/// and returns it marked as `cached`, so the screen shows it with a notice.
/// Without one, the failure goes out as it came. A 429 also goes out as
/// it came: the screen tells the player to try again in a moment (D-183),
/// not that there is no connection.
///
/// It wraps the whole chain of `GetLeaderboard`, so every attempt is
/// retried and logged before it looks at the cache. It only sees an
/// [Either]: the cache never throws.
final class LeaderboardCacheProxy
    extends Aspect<LeaderboardQuery, LeaderboardPage> {
  /// Keeps in [_cache] each page [inner] gives, and reads it back when
  /// [inner] cannot reach the API.
  LeaderboardCacheProxy(super.inner, this._cache);

  final ILeaderboardCache _cache;

  @override
  Type get kind => LeaderboardCacheProxy;

  @override
  Future<Either<AppFailure, LeaderboardPage>> execute(
    LeaderboardQuery command,
  ) async {
    // Read before the request: if the active profile changes while it runs,
    // the page that comes is not kept (H-04, D-246).
    final generation = _cache.generation;
    final result = await inner.execute(command);
    switch (result) {
      case Right(:final value):
        await _cache.write(command, value, generation);
        return result;
      case Left(value: NetworkFailure(tooManyRequests: false)):
        final last = await _cache.read(command);
        return last == null ? result : Right(last.asCached());
      case Left():
        return result;
    }
  }
}
