import '../game_keys.dart';
import '../level.dart';

/// The levels the server publishes (ARQ-03 §4, LVL-01, RN-COM-77).
///
/// It throws a `NetworkException` when the server cannot be reached or
/// answers with an error (D-161): the use case never catches it. It checks
/// the answer against the contract before it builds a [LevelPage] (at most
/// [LevelPage.maxLevels] levels, a cursor of at most
/// [LevelPage.maxCursorLength] characters) and throws an `AppException` if
/// it does not follow it (SEC-MOB-06).
abstract interface class ILevelGateway {
  /// One page of the levels of [game] created or updated after the cursor
  /// [since], or the first page if [since] is `null` (RN-COM-77, D-48).
  ///
  /// The page has the levels of the cell shape of [game] and the ones of
  /// topology `any` (RN-COM-75), each one already read against the common
  /// part of the contract (SEC-MOB-06). It always asks for pages of
  /// [LevelPage.maxLevels], so a page with fewer is the last one.
  Future<LevelPage> fetchPublished(GameKey game, {String? since});
}

/// One page of the levels the server published after a cursor
/// (`LevelPage` of the contract, RN-COM-77).
///
/// The gateway drops a level that does not follow the common part of the
/// contract and only counts it in [rejected] (D-200), so one broken level
/// never stops the rest of the page.
final class LevelPage {
  /// A page with [levels], [rejected] levels that did not follow the
  /// contract, and the [nextCursor] to send next time.
  ///
  /// Throws an [ArgumentError] if [nextCursor] is empty or longer than
  /// [maxCursorLength], [rejected] is negative or the page has more than
  /// [maxLevels] levels: the gateway checks the answer first, so that is a
  /// programming error.
  LevelPage({
    required List<LevelDefinition> levels,
    required this.nextCursor,
    this.rejected = 0,
  }) : levels = List.unmodifiable(levels) {
    if (nextCursor.isEmpty || nextCursor.length > maxCursorLength) {
      throw ArgumentError.value(
        nextCursor.length,
        'nextCursor',
        'must have 1 to $maxCursorLength characters',
      );
    }
    if (rejected < 0) {
      throw ArgumentError.value(rejected, 'rejected', 'must be ≥ 0');
    }
    if (received > maxLevels) {
      throw ArgumentError.value(received, 'levels', 'over $maxLevels');
    }
  }

  /// The most levels a page has (`LevelPage.levels.maxItems`, RN-COM-77).
  static const maxLevels = 100;

  /// The longest cursor (`LevelPage.nextCursor.maxLength`, RN-COM-77).
  static const maxCursorLength = 200;

  /// The levels that follow the common part of the contract.
  final List<LevelDefinition> levels;

  /// How many levels of the page did not follow the contract (D-200).
  final int rejected;

  /// The opaque cursor to send next time, even if the page is empty.
  final String nextCursor;

  /// How many levels the server sent.
  int get received => levels.length + rejected;

  /// Whether this is the last page: a full page may have more after it.
  bool get isLast => received < maxLevels;

  @override
  String toString() => 'LevelPage(${levels.length} levels, $rejected rejected)';
}
