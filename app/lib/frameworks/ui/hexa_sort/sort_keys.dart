import 'package:flutter/widgets.dart';

/// The stable keys of the Hexa Sort screen (#174): a test finds the goals
/// and the tray by them, not by their type or position (Martin, cap. 28,
/// p. 251).
abstract final class SortKeys {
  /// The goals met out of the level's goals (RN-HS-52).
  static const goals = ValueKey<String>('sort-goals');

  /// The best attempt of the level on the victory sheet (DIS-09).
  static const victoryBest = ValueKey<String>('sort-victory-best');

  /// The stack the tray offers (RN-HS-20).
  static const tray = ValueKey<String>('sort-tray');
}
