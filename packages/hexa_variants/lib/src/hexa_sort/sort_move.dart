import 'package:hexa_engine/hexa_engine.dart';

/// A placement or a power in Hexa Sort.
sealed class SortMove<C extends Coord> {
  const SortMove();
}

/// A regular Hexa Sort move: put the stack of the tray on [cell]
/// (RN-HS-30).
final class PlaceStack<C extends Coord> extends SortMove<C> {
  /// A move that places the tray's stack on [cell].
  const PlaceStack(this.cell);

  /// Where the stack goes.
  final C cell;

  @override
  bool operator ==(Object other) =>
      other is PlaceStack<C> && other.cell == cell;

  @override
  int get hashCode => cell.hashCode;

  @override
  String toString() => 'PlaceStack($cell)';
}

/// Removes a whole stack to free its cell (RN-HS-91).
final class SortHammer<C extends Coord> extends SortMove<C> {
  const SortHammer(this.cell);

  static const id = 'sort-hammer';
  static const spec = PowerSpec(id, target: PowerTarget.cell, isRescue: true);

  final C cell;

  @override
  bool operator ==(Object other) =>
      other is SortHammer<C> && other.cell == cell;

  @override
  int get hashCode => cell.hashCode;

  @override
  String toString() => 'SortHammer($cell)';
}

/// Exchanges two stacks in the order the player chose them (RN-HS-92).
final class SortSwap<C extends Coord> extends SortMove<C> {
  const SortSwap(this.first, this.second);

  static const id = 'sort-swap';
  static const spec = PowerSpec(id, target: PowerTarget.twoCells);

  final C first;
  final C second;

  @override
  bool operator ==(Object other) =>
      other is SortSwap<C> && other.first == first && other.second == second;

  @override
  int get hashCode => Object.hash(first, second);

  @override
  String toString() => 'SortSwap($first, $second)';
}

/// Discards the tray stack and draws the next one (RN-HS-93).
final class SortReroll<C extends Coord> extends SortMove<C> {
  const SortReroll();

  static const id = 'sort-reroll';
  static const spec = PowerSpec(id, changesBoard: false);

  @override
  bool operator ==(Object other) => other is SortReroll<C>;

  @override
  int get hashCode => (SortReroll).hashCode;

  @override
  String toString() => 'SortReroll()';
}

/// Builds a power from the tapped cell, ordered pair of cells, or no target.
SortMove<C>? sortPowerMoveOf<C extends Coord>(String powerId, Object? target) =>
    switch ((powerId, target)) {
      (SortHammer.id, final C cell) => SortHammer(cell),
      (SortSwap.id, (final C first, final C second)) => SortSwap(first, second),
      (SortReroll.id, null) => SortReroll<C>(),
      _ => null,
    };
