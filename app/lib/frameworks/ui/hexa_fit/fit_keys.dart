import 'package:flutter/widgets.dart';

/// The stable keys of the Hexa Fit screen (#174): a test finds what the
/// player sees by them.
abstract final class FitKeys {
  /// The chip with the time of the game.
  static const time = ValueKey<String>('fit-time');

  /// The chip with the moves made.
  static const moves = ValueKey<String>('fit-moves');

  /// The chip with the moves that earn a star.
  static const starMoves = ValueKey<String>('fit-star-moves');

  /// The chip with the time that earns a star.
  static const starTime = ValueKey<String>('fit-star-time');

  /// The list of pieces of the tray.
  static const tray = ValueKey<String>('fit-tray');

  /// The slot of the piece [index] of the level.
  static ValueKey<String> piece(int index) =>
      ValueKey<String>('fit-piece-$index');
}
