import 'package:flutter/widgets.dart';

/// The stable keys of the level selection (#174): a test finds what the
/// player sees by them, not by the type or the position of a widget, so
/// changing the layout of the screen breaks no test (Martin, cap. 28,
/// p. 251).
abstract final class LevelSelectKeys {
  /// The message shown while the levels are read, or when they could not be.
  static const message = ValueKey<String>('levels-message');

  /// The button that reads the levels again.
  static const retry = ValueKey<String>('levels-retry');

  /// The chip with the levels completed.
  static const progress = ValueKey<String>('levels-progress');

  /// The chip of the game.
  static const gameChip = ValueKey<String>('levels-game-chip');

  /// What scrolls: the path of the levels.
  static const path = ValueKey<String>('levels-path');

  /// The bubble of the level [id].
  static ValueKey<String> level(String id) => ValueKey<String>('level-$id');

  /// The stars under the level [id].
  static ValueKey<String> stars(String id) => ValueKey<String>('stars-$id');

  /// The notice that says what opens a locked level.
  static const lockedNotice = ValueKey<String>('levels-locked-notice');

  /// Abi celebrating, when every level is completed.
  static const abi = ValueKey<String>('levels-abi');

  /// The button that opens the chosen level.
  static const play = ValueKey<String>('levels-play');
}
