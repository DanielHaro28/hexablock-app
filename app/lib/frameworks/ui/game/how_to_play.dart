import '../screens/home/home_game.dart';

/// The short explanation of a variant that "How to play" shows (NAV-05), in
/// the player's language. Each variant gives its own in its `VariantModule`.
final class HowToPlay {
  /// The explanation made of [rules], [win] and [lose].
  const HowToPlay({required this.rules, required this.win, required this.lose});

  /// What the player does in a turn.
  final GameText rules;

  /// How the game is won, or that it cannot be.
  final GameText win;

  /// How the game is lost, or that it cannot be.
  final GameText lose;
}
