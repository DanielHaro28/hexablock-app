import '../screens/home/home_game.dart';

/// What the power bar says about one power of a game, in the player's
/// language (RN-POD-41, 42, RNF-50): its [name] and the [instruction] shown
/// while it waits for its target, or what it does if it needs none.
///
/// Each game gives the texts of its powers by their catalog `id`, as it
/// gives its "How to play", so the bar shows them without knowing the game
/// (POD-03, ARQ-02 §7.1).
final class PowerTexts {
  /// The texts [name] and [instruction] of one power.
  const PowerTexts({required this.name, required this.instruction});

  /// The name of the power.
  final GameText name;

  /// What to tap, or what the power does when it needs no tap.
  final GameText instruction;
}
