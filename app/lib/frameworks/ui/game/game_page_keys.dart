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

  /// The defeat sheet, over a game that is over (HL-05, PRG-02).
  static const gameOver = ValueKey<String>('game-over');

  /// The main button of the defeat sheet: a new game, or the same level
  /// again (PRG-02).
  static const retry = ValueKey<String>('game-retry');

  /// The button that ends a game in rescue.
  static const finishRescue = ValueKey<String>('game-finish-rescue');

  /// The score on a sheet at the end of a game.
  static const sheetScore = ValueKey<String>('game-sheet-score');

  /// The record on a sheet at the end of a game.
  static const sheetRecord = ValueKey<String>('game-sheet-record');

  /// The undo button, for a game that can undo (D-33, RN-COM-60).
  static const undo = ValueKey<String>('game-undo');

  /// The sheet that says the player won (RN-COM-31, RN-HM-51, PRG-01).
  static const victory = ValueKey<String>('game-victory');

  /// The chip of a sheet at the end of a game that says the score is a
  /// new record (D-235).
  static const newRecord = ValueKey<String>('game-new-record');

  /// The button of the victory sheet that keeps playing (RN-HM-51).
  static const keepPlaying = ValueKey<String>('game-keep-playing');

  /// The button of the victory sheet that starts a new game (RN-HM-51).
  static const newGame = ValueKey<String>('game-new-game');

  /// The button of the victory sheet that opens the next level (PRG-01).
  static const nextLevel = ValueKey<String>('game-next-level');

  /// The button of the victory sheet of the last level, back to the level
  /// selection (PRG-01).
  static const allLevels = ValueKey<String>('game-all-levels');

  /// The button of the victory sheet that plays the level again (PRG-01).
  static const repeatLevel = ValueKey<String>('game-repeat-level');

  /// Back to the menu: the link of the victory and defeat sheets (PRG-01,
  /// PRG-02) and the action of the pause sheet.
  static const backToMenu = ValueKey<String>('game-back-to-menu');

  /// The pause button of the top bar.
  static const pause = ValueKey<String>('game-pause');

  /// The «?» button of the top bar, which opens "How to play" (NAV-05).
  static const help = ValueKey<String>('game-help');

  /// The «?» button of the pause sheet (NAV-05).
  static const pauseHelp = ValueKey<String>('game-pause-help');

  /// The sheet of a paused game.
  static const pauseSheet = ValueKey<String>('game-pause-sheet');

  /// The sound effects switch of the pause sheet.
  static const pauseSound = ValueKey<String>('game-pause-sound');

  /// The music switch of the pause sheet.
  static const pauseMusic = ValueKey<String>('game-pause-music');

  /// Continue, on the pause sheet.
  static const resume = ValueKey<String>('game-resume');

  /// New game or restart level, on the pause sheet.
  static const restart = ValueKey<String>('game-restart');

  /// The confirmation to leave a game.
  static const leaveSheet = ValueKey<String>('game-leave-sheet');

  /// Keep playing, on the confirmation.
  static const stay = ValueKey<String>('game-stay');

  /// Leave, on the confirmation.
  static const leave = ValueKey<String>('game-leave');
}
