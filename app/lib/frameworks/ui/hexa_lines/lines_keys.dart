import 'package:flutter/widgets.dart';

/// The stable keys of the Hexa Lines screen (#174): a test finds the pieces
/// of the tray by them, not by their type or their index among the widgets
/// (Martin, cap. 28, p. 251).
abstract final class LinesKeys {
  /// The piece of tray [slot] (from 0) that the player can drag; there is
  /// none once the slot is empty (D-133).
  static ValueKey<String> piece(int slot) => ValueKey('lines-piece-$slot');
}
