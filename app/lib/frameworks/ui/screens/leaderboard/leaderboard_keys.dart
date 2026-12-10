import 'package:flutter/widgets.dart';

/// The stable keys of the leaderboard (#174): a test finds what the player
/// sees by them, not by the type or the position of a widget.
abstract final class LeaderboardKeys {
  /// The tab of the game [gameId].
  static ValueKey<String> game(String gameId) =>
      ValueKey<String>('leaderboard-game-$gameId');

  /// The level selector.
  static const levels = ValueKey<String>('leaderboard-levels');

  /// The position [rank], on the podium or in the list.
  static ValueKey<String> position(int rank) =>
      ValueKey<String>('leaderboard-position-$rank');

  /// The player's own row.
  static const me = ValueKey<String>('leaderboard-me');

  /// The placeholder shown while the ranking loads.
  static const loading = ValueKey<String>('leaderboard-loading');

  /// The notice over a saved ranking (D-212).
  static const saved = ValueKey<String>('leaderboard-saved');

  /// The button that asks for the ranking again.
  static const retry = ValueKey<String>('leaderboard-retry');

  /// The invitation shown to a guest.
  static const invitation = ValueKey<String>('leaderboard-invitation');

  /// The «Sign in» button of the invitation.
  static const signIn = ValueKey<String>('leaderboard-sign-in');
}
