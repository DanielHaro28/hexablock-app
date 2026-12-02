import 'package:flutter/widgets.dart';

/// The stable keys of the game screen (#174): a test finds what the player
/// sees by them, not by the type or the position of a widget, so changing
/// the layout of the screen breaks no test (Martin, cap. 28, p. 251).
abstract final class GamePageKeys {
  /// The board.
  static const board = ValueKey<String>('game-board');

  /// The value of the score marker (page 26 of the design, D-66).
  static const score = ValueKey<String>('game-score');

  /// The value of the record marker, for a variant that keeps one (page
  /// 26 of the design, D-66).
  static const record = ValueKey<String>('game-record');

  /// The value of the moves marker, for a variant that counts them
  /// (REVISION-DISENO DIS-09, D-192).
  static const moves = ValueKey<String>('game-moves');

  /// The notice that the level is cleared (HS-05, D-192).
  static const levelCleared = ValueKey<String>('game-level-cleared');

  /// The message shown when the game could not start (D-167).
  static const notStarted = ValueKey<String>('game-not-started');

  /// The notice that the game is over (HL-05, D-141).
  static const gameOver = ValueKey<String>('game-over');
}
