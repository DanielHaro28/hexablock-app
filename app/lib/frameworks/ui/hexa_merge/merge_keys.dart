import 'package:flutter/widgets.dart';

/// The stable keys of the Hexa Merge modifiers (#174, T-35): a test finds
/// what the board shows by them, using opaque `cellKey`s.
abstract final class MergeKeys {
  /// The stone drawn on [cellKey] (RN-HM-101).
  static ValueKey<String> stone(String cellKey) =>
      ValueKey<String>('merge-stone-$cellKey');

  /// The mark of the tile asleep on [cellKey] (RN-HM-102).
  static ValueKey<String> asleep(String cellKey) =>
      ValueKey<String>('merge-asleep-$cellKey');

  /// The flower drawn on [cellKey] (RN-HM-103).
  static ValueKey<String> flower(String cellKey) =>
      ValueKey<String>('merge-flower-$cellKey');

  /// The line under the markers that says which modifiers are on the board.
  static const modifiers = ValueKey<String>('merge-modifiers');
}
