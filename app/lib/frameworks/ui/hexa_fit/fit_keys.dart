import 'package:flutter/widgets.dart';

import '../../../adapters/presentation/hexa_fit/fit_presentation_models.dart';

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

  /// The «Rotar» button of the bottom bar (HF-03).
  static const rotate = ValueKey<String>('fit-rotate');

  /// The «Deshacer» button of the bottom bar (HF-05).
  static const undo = ValueKey<String>('fit-undo');

  /// The «Rehacer» button of the bottom bar (HF-05).
  static const redo = ValueKey<String>('fit-redo');

  /// The mark on the slot of the selected piece, the last one touched
  /// (HF-03). There is at most one.
  static const selectedPiece = ValueKey<String>('fit-selected-piece');

  /// What the Bee Eye said.
  static const eyeVerdict = ValueKey<String>('fit-eye-verdict');

  /// The red mark of the placed piece [index], which is in no solution.
  static ValueKey<String> eyeMark(int index) =>
      ValueKey<String>('fit-eye-mark-$index');

  /// The spin of the piece [index] when it is turned (HF-03).
  static ValueKey<String> turnSpin(int index) =>
      ValueKey<String>('fit-turn-spin-$index');

  /// The fade of the piece [index] when it is turned and the device asks to
  /// reduce motion (HF-03).
  static ValueKey<String> turnFade(int index) =>
      ValueKey<String>('fit-turn-fade-$index');

  /// The slot of the piece [index] of the level.
  static ValueKey<String> piece(int index) =>
      ValueKey<String>('fit-piece-$index');

  /// The anchor drawn on the placed piece [index] (RN-HF-100).
  static ValueKey<String> anchor(int index) =>
      ValueKey<String>('fit-anchor-$index');

  /// The lock on the slot of the piece [index], which does not turn
  /// (RN-HF-102).
  static ValueKey<String> noRotate(int index) =>
      ValueKey<String>('fit-no-rotate-$index');

  /// The line that explains [modifier] on a level that has it.
  static ValueKey<String> notice(FitModifierVisual modifier) =>
      ValueKey<String>('fit-notice-${modifier.keyName}');

  /// The stars of the victory sheet (HF-06).
  static const victoryStars = Key('fit-victory-stars');

  /// What was missing for the other stars.
  static const victoryMissing = Key('fit-victory-missing');

  /// The time of the victory.
  static const victoryTime = Key('fit-victory-time');

  /// The moves of the victory.
  static const victoryMoves = Key('fit-victory-moves');

  /// The best attempt of the level.
  static const victoryBest = Key('fit-victory-best');
}
