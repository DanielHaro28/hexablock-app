import 'package:hexa_application/hexa_application.dart';

/// What the leaderboard draws: the game and level chosen, the levels to
/// choose from, and the ranking itself (NAV-07).
final class LeaderboardState {
  /// The ranking of [gameId], or of its level [levelId], with the levels
  /// [levels] to choose from. It is loading unless [content] says
  /// otherwise.
  LeaderboardState({
    required this.gameId,
    this.levelId,
    List<LevelDefinition> levels = const [],
    this.content = const LeaderboardLoading(),
  }) : levels = List.unmodifiable(levels);

  /// The game chosen.
  final String gameId;

  /// The level chosen, or `null` for all of them.
  final String? levelId;

  /// The levels of the game in order, empty for a game without levels. The
  /// selector names each one by its number (`LevelDefinition.order`).
  final List<LevelDefinition> levels;

  /// The ranking, as far as it got.
  final LeaderboardContent content;
}

/// How far the ranking got.
sealed class LeaderboardContent {
  const LeaderboardContent();
}

/// The ranking is on its way.
final class LeaderboardLoading extends LeaderboardContent {
  /// Not ready yet.
  const LeaderboardLoading();
}

/// The ranking [page], fresh or the last one downloaded
/// (`LeaderboardPage.cached`).
final class LeaderboardShown extends LeaderboardContent {
  /// The ranking [page].
  const LeaderboardShown(this.page);

  /// The page to draw.
  final LeaderboardPage page;
}

/// There is no ranking to draw, because of [failure].
final class LeaderboardNotShown extends LeaderboardContent {
  /// The ranking was not read because of [failure].
  const LeaderboardNotShown(this.failure);

  /// Why; the screen turns it into a text (RNF-50).
  final AppFailure failure;
}
