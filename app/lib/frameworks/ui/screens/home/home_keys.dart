import 'package:flutter/widgets.dart';

/// The stable keys of the home screen (#174): a test finds what the player
/// sees by them, not by the type or the position of a widget, so changing
/// the layout of the screen breaks no test (Martin, cap. 28, p. 251).
abstract final class HomeKeys {
  /// The name of the suite.
  static const title = ValueKey<String>('home-title');

  /// What scrolls: everything under the top bar.
  static const scroll = ValueKey<String>('home-scroll');

  /// The notice of a saved game that could not be opened (D-222).
  static const unreadableSave = ValueKey<String>('home-unreadable-save');

  /// The button that opens the leaderboard.
  static const leaderboard = ValueKey<String>('home-leaderboard');

  /// The card of the game [gameId].
  static ValueKey<String> card(String gameId) =>
      ValueKey<String>('home-card-$gameId');
}
