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
  /// (REVISION-DISENO DIS-09, D-194).
  static const moves = ValueKey<String>('game-moves');

  /// The message shown when the game could not start (D-167).
  static const notStarted = ValueKey<String>('game-not-started');

  /// The button that goes back to the level selection when the chosen
  /// level is no longer there (D-197).
  static const backToLevels = ValueKey<String>('game-back-to-levels');

  /// The notice that the game is over (HL-05, D-141).
  static const gameOver = ValueKey<String>('game-over');

  /// The undo button, for a game that can undo (D-33, RN-COM-60).
  static const undo = ValueKey<String>('game-undo');

  /// The notice that the player won (RN-COM-31, RN-HM-51).
  static const victory = ValueKey<String>('game-victory');

  /// The button of the victory notice that keeps playing (RN-HM-51).
  static const keepPlaying = ValueKey<String>('game-keep-playing');

  /// The button of the victory notice that starts a new game (RN-HM-51).
  static const newGame = ValueKey<String>('game-new-game');

  static const pause = ValueKey<String>('game-pause');

  static const pauseSheet = ValueKey<String>('game-pause-sheet');

  static const resume = ValueKey<String>('game-resume');

  static const restart = ValueKey<String>('game-restart');

  static const backToMenu = ValueKey<String>('game-back-to-menu');

  static const leaveSheet = ValueKey<String>('game-leave-sheet');

  static const stay = ValueKey<String>('game-stay');

  static const leave = ValueKey<String>('game-leave');
}
