import 'package:flutter/widgets.dart';
import 'package:hexa_engine/hexa_engine.dart';

/// The stable keys of the Hexa Merge modifiers (#174): a test finds what
/// the board shows by them, not by their type or position (Martin, cap.
/// 28, p. 251).
abstract final class MergeKeys {
  /// The stone drawn on [cell] (RN-HM-101).
  static ValueKey<String> stone(Coord cell) =>
      ValueKey<String>('merge-stone-$cell');

  /// The mark of the tile asleep on [cell] (RN-HM-102).
  static ValueKey<String> asleep(Coord cell) =>
      ValueKey<String>('merge-asleep-$cell');

  /// The flower drawn on [cell] (RN-HM-103).
  static ValueKey<String> flower(Coord cell) =>
      ValueKey<String>('merge-flower-$cell');

  /// The line under the markers that says which modifiers are on the board.
  static const modifiers = ValueKey<String>('merge-modifiers');
}
